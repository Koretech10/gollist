<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\ApiResource;

use App\Domain\User\Entity\User;
use App\Repository\Sync\OperationRepository;
use App\Repository\User\UserRepository;
use App\Tests\Helper\UserSessionTrait;
use PHPUnit\Framework\Attributes\DataProvider;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;
use Symfony\Component\Clock\Test\ClockSensitiveTrait;

class OperationBatchReceiptTest extends WebTestCase
{
    use ClockSensitiveTrait;
    use UserSessionTrait;

    private const string DEVICE_ID = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string ITEM_ID = '01JFZ9B0000000000000000001';
    // 2026-12-23 10:00:00 UTC, l’heure du serveur pendant les tests.
    private const int NOW_MILLISECONDS = 1798020000000;

    private string $plainToken;

    private string $aliceId;

    protected function setUp(): void
    {
        $this->client = self::createClient();
        self::mockTime('2026-12-23 10:00:00');
        $this->createUser('alice', 'secret-password');
        $this->plainToken = $this->openSession('alice', 'secret-password');
        $alice = self::getContainer()->get(UserRepository::class)->findOneBy(['username' => 'alice']);
        \assert($alice instanceof User);
        $this->aliceId = $alice->getId();
    }

    public function testRecordsABatchAndAcknowledgesEachOperation(): void
    {
        $this->pushOperations([
            $this->buildOperation(['id' => '01JFZA00000000000000000001']),
            $this->buildOperation(['id' => '01JFZA00000000000000000002', 'hlc' => self::buildHlc(1), 'value' => 'pain']),
        ]);

        self::assertResponseStatusCodeSame(200);
        self::assertSame(
            ['operations' => [
                ['id' => '01JFZA00000000000000000001', 'serverSequence' => 1],
                ['id' => '01JFZA00000000000000000002', 'serverSequence' => 2],
            ]],
            $this->getResponseData(),
        );
        $recordedOperation = self::getContainer()->get(OperationRepository::class)->find('01JFZA00000000000000000002');
        self::assertNotNull($recordedOperation);
        self::assertSame('alice', $recordedOperation->getAuthor()->getUsername());
        self::assertSame('pain', $recordedOperation->getValue());
        self::assertSame(self::buildHlc(1), (string) $recordedOperation->getHlc());
    }

    public function testNumbersTheNextBatchAfterThePreviousOne(): void
    {
        $this->pushOperations([$this->buildOperation(['id' => '01JFZA00000000000000000001'])]);
        $this->pushOperations([$this->buildOperation(['id' => '01JFZA00000000000000000002', 'hlc' => self::buildHlc(1)])]);

        self::assertSame(
            ['operations' => [['id' => '01JFZA00000000000000000002', 'serverSequence' => 2]]],
            $this->getResponseData(),
        );
    }

    public function testRecordsABatchSentTwiceOnlyOnce(): void
    {
        $operationBatch = [
            $this->buildOperation(['id' => '01JFZA00000000000000000001']),
            $this->buildOperation(['id' => '01JFZA00000000000000000002', 'hlc' => self::buildHlc(1)]),
        ];
        $this->pushOperations($operationBatch);
        $firstReceipt = $this->getResponseData();

        $this->pushOperations($operationBatch);

        self::assertResponseStatusCodeSame(200);
        self::assertSame($firstReceipt, $this->getResponseData());
        self::assertSame(2, self::getContainer()->get(OperationRepository::class)->count());
    }

    public function testAcknowledgesAnOperationSentTwiceInTheSameBatchOnce(): void
    {
        $operation = $this->buildOperation(['id' => '01JFZA00000000000000000001']);

        $this->pushOperations([$operation, $operation]);

        self::assertSame(
            ['operations' => [['id' => '01JFZA00000000000000000001', 'serverSequence' => 1]]],
            $this->getResponseData(),
        );
    }

    public function testAcceptsAnHlcFiveMinutesAheadOfTheServerClock(): void
    {
        $this->pushOperations([$this->buildOperation(['hlc' => self::buildHlc(5 * 60_000)])]);

        self::assertResponseStatusCodeSame(200);
    }

    /**
     * @param array<string, mixed> $operationOverrides
     */
    #[DataProvider('provideInvalidOperations')]
    public function testRejectsTheWholeBatchForAnInvalidOperation(array $operationOverrides, string $expectedPropertyPath): void
    {
        if ('usurped' === ($operationOverrides['author'] ?? null)) {
            $this->createUser('bob', 'other-password');
            $bob = self::getContainer()->get(UserRepository::class)->findOneBy(['username' => 'bob']);
            \assert($bob instanceof User);
            $operationOverrides['author'] = $bob->getId();
        }

        $this->pushOperations([
            $this->buildOperation(['id' => '01JFZA00000000000000000001']),
            $this->buildOperation(['id' => '01JFZA00000000000000000002', 'hlc' => self::buildHlc(1), ...$operationOverrides]),
        ]);

        self::assertResponseStatusCodeSame(422);
        self::assertResponseHeaderSame('content-type', 'application/problem+json');
        $violations = $this->getResponseData()['violations'] ?? null;
        \assert(\is_array($violations));
        self::assertSame(
            [$expectedPropertyPath],
            \array_map(static fn (mixed $violation): mixed => \is_array($violation) ? $violation['propertyPath'] : null, $violations),
        );
        self::assertSame(0, self::getContainer()->get(OperationRepository::class)->count());
    }

    public function testQuotesTheRejectedValueOnceInTheViolationMessage(): void
    {
        $this->pushOperations([$this->buildOperation(['entityId' => 'article-1'])]);

        self::assertResponseStatusCodeSame(422);
        $violations = $this->getResponseData()['violations'] ?? null;
        \assert(\is_array($violations) && \is_array($violations[0] ?? null));
        self::assertSame('L’identifiant de l’entité "article-1" n’est pas un ULID.', $violations[0]['message'] ?? null);
    }

    /**
     * @return iterable<string, array{array<string, mixed>, string}>
     */
    public static function provideInvalidOperations(): iterable
    {
        yield 'auteur usurpé' => [['author' => 'usurped'], 'operations[1].author'];
        yield 'HLC en avance de plus de 5 minutes' => [['hlc' => self::buildHlc(5 * 60_000 + 1)], 'operations[1].hlc'];
        yield 'HLC mal formé' => [['hlc' => '1798020000000-0000'], 'operations[1].hlc'];
        yield 'HLC avec un caractère nul' => [['hlc' => "1798020000000\0"], 'operations[1].hlc'];
        yield 'identifiant avec un caractère nul' => [['entityId' => "01JFZ9B\0", 'field' => 'category', 'value' => '01JFZ9C0000000000000000001'], 'operations[1].entityId'];
        yield 'HLC d’un autre appareil' => [['hlc' => \sprintf('%d-0001-01JFZ8Q3V2N6R4T7W9X0Y1Z2B4', self::NOW_MILLISECONDS)], 'operations[1].hlc'];
        yield 'identifiant qui n’est pas un ULID' => [['entityId' => 'article-1'], 'operations[1].entityId'];
        yield 'genre inconnu' => [['kind' => 'move'], 'operations[1].kind'];
        yield 'type d’entité inconnu' => [['entityType' => 'User'], 'operations[1].entityType'];
        yield 'champ hors de la liste blanche' => [['field' => 'checkedBy'], 'operations[1].field'];
        yield 'modification sans champ' => [['field' => null], 'operations[1].field'];
        yield 'modification sans previousHlc' => [['previousHlc' => null], 'operations[1].previousHlc'];
        $itemValue = [
            'shoppingList' => '01JFZ9A0000000000000000001',
            'category' => '01JFZ9C0000000000000000001',
            'label' => 'lait',
            'isChecked' => false,
            'position' => 'a0',
        ];
        $itemCreation = ['kind' => 'create', 'field' => null, 'previousHlc' => null];
        yield 'création qui nomme un champ' => [['kind' => 'create', 'value' => $itemValue, 'previousHlc' => null], 'operations[1].field'];
        yield 'création sans l’entité complète' => [['kind' => 'create', 'field' => null, 'value' => 'lait', 'previousHlc' => null], 'operations[1].value'];
        yield 'création sans une clé de l’entité' => [[...$itemCreation, 'value' => \array_diff_key($itemValue, ['position' => true])], 'operations[1].value[position]'];
        yield 'création avec une clé inconnue' => [[...$itemCreation, 'value' => [...$itemValue, 'checkedBy' => 'alice']], 'operations[1].value[checkedBy]'];
        yield 'création avec un booléen en nombre' => [[...$itemCreation, 'value' => [...$itemValue, 'isChecked' => 0]], 'operations[1].value[isChecked]'];
        yield 'création avec une référence qui n’est pas un ULID' => [[...$itemCreation, 'value' => [...$itemValue, 'category' => 'frais']], 'operations[1].value[category]'];
        yield 'libellé qui n’est pas un texte' => [['value' => 12], 'operations[1].value'];
        yield 'libellé vide' => [['value' => '  '], 'operations[1].value'];
        yield 'libellé trop long' => [['value' => \str_repeat('é', 256)], 'operations[1].value'];
        yield 'libellé avec un caractère nul' => [['value' => "lait\0"], 'operations[1].value'];
        yield 'case cochée à null' => [['field' => 'isChecked', 'value' => null], 'operations[1].value'];
        yield 'position hors de l’alphabet' => [['field' => 'position', 'value' => 'a-0'], 'operations[1].value'];
        yield 'création avec previousHlc' => [['kind' => 'create', 'field' => null, 'value' => $itemValue], 'operations[1].previousHlc'];
        yield 'suppression avec une valeur' => [['kind' => 'delete', 'field' => null], 'operations[1].value'];
        yield 'suppression sans previousHlc' => [['kind' => 'delete', 'field' => null, 'value' => null, 'previousHlc' => null], 'operations[1].previousHlc'];
    }

    public function testRejectsTwoOperationsWithTheSameHlcInABatch(): void
    {
        $this->pushOperations([
            $this->buildOperation(['id' => '01JFZA00000000000000000001']),
            $this->buildOperation(['id' => '01JFZA00000000000000000002']),
        ]);

        $this->assertRejectsTheHlcOf('operations[1].hlc');
        self::assertSame(0, self::getContainer()->get(OperationRepository::class)->count());
    }

    public function testRejectsTheHlcOfARecordedOperation(): void
    {
        $this->pushOperations([$this->buildOperation(['id' => '01JFZA00000000000000000001'])]);

        $this->pushOperations([
            $this->buildOperation(['id' => '01JFZA00000000000000000002', 'hlc' => self::buildHlc(1)]),
            $this->buildOperation(['id' => '01JFZA00000000000000000003']),
        ]);

        $this->assertRejectsTheHlcOf('operations[1].hlc');
        self::assertSame(1, self::getContainer()->get(OperationRepository::class)->count());
    }

    public function testRejectsAnItemPutInACategoryOfAnotherList(): void
    {
        $creation = ['kind' => 'create', 'field' => null, 'previousHlc' => null];
        $this->pushOperations([
            $this->buildOperation([
                ...$creation,
                'id' => '01JFZA00000000000000000001',
                'entityType' => 'Category',
                'entityId' => '01JFZ9C0000000000000000001',
                'value' => ['shoppingList' => '01JFZ9A0000000000000000001', 'name' => 'Frais', 'position' => 'a0', 'isDefault' => false],
            ]),
            $this->buildOperation([
                ...$creation,
                'id' => '01JFZA00000000000000000002',
                'hlc' => self::buildHlc(1),
                'value' => ['shoppingList' => '01JFZ9A0000000000000000002', 'category' => '01JFZ9C0000000000000000001', 'label' => 'lait', 'isChecked' => false, 'position' => 'a0'],
            ]),
        ]);

        self::assertResponseStatusCodeSame(422);
        $violations = $this->getResponseData()['violations'] ?? null;
        \assert(\is_array($violations) && \is_array($violations[0] ?? null));
        self::assertSame('operations[1].value', $violations[0]['propertyPath'] ?? null);
    }

    public function testRejectsABatchWithoutSession(): void
    {
        $this->plainToken = 'unknown-token';

        $this->pushOperations([$this->buildOperation([])]);

        self::assertResponseStatusCodeSame(401);
    }

    private function assertRejectsTheHlcOf(string $expectedPropertyPath): void
    {
        self::assertResponseStatusCodeSame(422);
        $violations = $this->getResponseData()['violations'] ?? null;
        \assert(\is_array($violations) && \is_array($violations[0] ?? null));
        self::assertCount(1, $violations);
        self::assertSame($expectedPropertyPath, $violations[0]['propertyPath'] ?? null);
    }

    /**
     * @param list<array<string, mixed>> $operations
     */
    private function pushOperations(array $operations): void
    {
        $this->client->request(
            'POST',
            '/api/operations',
            server: [
                'CONTENT_TYPE' => 'application/json',
                'HTTP_ACCEPT' => 'application/json',
                'HTTP_AUTHORIZATION' => \sprintf('Bearer %s', $this->plainToken),
            ],
            content: \json_encode(['operations' => $operations], \JSON_THROW_ON_ERROR),
        );
    }

    /**
     * Une modification valide du libellé d’un article par alice.
     *
     * @param array<string, mixed> $operationOverrides
     *
     * @return array<string, mixed>
     */
    private function buildOperation(array $operationOverrides): array
    {
        return [
            'id' => '01JFZA00000000000000000001',
            'actionId' => '01JFZA00000000000000000099',
            'deviceId' => self::DEVICE_ID,
            'author' => $this->aliceId,
            'kind' => 'update',
            'entityType' => 'Item',
            'entityId' => self::ITEM_ID,
            'field' => 'label',
            'value' => '2 L lait',
            'hlc' => self::buildHlc(0),
            'previousHlc' => '1798019000000-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3',
            ...$operationOverrides,
        ];
    }

    /**
     * HLC de l’appareil, en avance de $advanceMilliseconds sur l’heure du serveur.
     */
    private static function buildHlc(int $advanceMilliseconds): string
    {
        return \sprintf('%d-0000-%s', self::NOW_MILLISECONDS + $advanceMilliseconds, self::DEVICE_ID);
    }
}
