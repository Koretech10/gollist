<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\ApiResource;

use App\Domain\Sync\Entity\Operation;
use App\Domain\Sync\Enum\OperationKind;
use App\Domain\Sync\ValueObject\Hlc;
use App\Domain\User\Entity\User;
use App\Repository\User\UserRepository;
use App\Tests\Helper\UserSessionTrait;
use Doctrine\ORM\EntityManagerInterface;
use PHPUnit\Framework\Attributes\DataProvider;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;

class OperationCatchUpTest extends WebTestCase
{
    use UserSessionTrait;

    private const string DEVICE_ID = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string ITEM_ID = '01JFZ9B0000000000000000001';

    private string $plainToken;

    private User $alice;

    protected function setUp(): void
    {
        $this->client = self::createClient();
        $this->createUser('alice', 'secret-password');
        $this->plainToken = $this->openSession('alice', 'secret-password');
        $alice = self::getContainer()->get(UserRepository::class)->findOneBy(['username' => 'alice']);
        self::assertNotNull($alice);
        $this->alice = $alice;
    }

    public function testReturnsTheOperationsRecordedSinceASequence(): void
    {
        $this->recordOperations(1, 3);

        $this->catchUp('1');

        self::assertResponseStatusCodeSame(200);
        self::assertSame(
            [
                'operations' => [
                    [
                        'id' => '01JFZA00000000000000000002',
                        'actionId' => '01JFZD00000000000000000002',
                        'deviceId' => self::DEVICE_ID,
                        'author' => $this->alice->getId(),
                        'kind' => 'update',
                        'entityType' => 'Item',
                        'entityId' => self::ITEM_ID,
                        'field' => 'label',
                        'value' => '2 L lait',
                        'hlc' => '1734567890002-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3',
                        'previousHlc' => '1734567890000-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3',
                        'serverSequence' => 2,
                    ],
                    // Une suppression garde ses clés vides, à null.
                    [
                        'id' => '01JFZA00000000000000000003',
                        'actionId' => '01JFZD00000000000000000003',
                        'deviceId' => self::DEVICE_ID,
                        'author' => $this->alice->getId(),
                        'kind' => 'delete',
                        'entityType' => 'Item',
                        'entityId' => self::ITEM_ID,
                        'field' => null,
                        'value' => null,
                        'hlc' => '1734567890003-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3',
                        'previousHlc' => '1734567890000-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3',
                        'serverSequence' => 3,
                    ],
                ],
                'hasMore' => false,
            ],
            $this->getResponseData(),
        );
    }

    public function testReturnsNothingToAnUpToDateDevice(): void
    {
        $this->recordOperations(1, 3);

        $this->catchUp('3');

        self::assertResponseStatusCodeSame(200);
        self::assertSame(['operations' => [], 'hasMore' => false], $this->getResponseData());
    }

    public function testReturnsNothingFromAnEmptyJournal(): void
    {
        $this->catchUp('0');

        self::assertResponseStatusCodeSame(200);
        self::assertSame(['operations' => [], 'hasMore' => false], $this->getResponseData());
    }

    public function testCatchesUpFromTheOperationJustBeforeTheKeptJournal(): void
    {
        $this->recordOperations(5, 6);

        $this->catchUp('4');

        self::assertResponseStatusCodeSame(200);
        self::assertSame([5, 6], $this->getReturnedSequences());
    }

    public function testReturnsAThousandOperationsAtATime(): void
    {
        $this->recordOperations(1, 1001);

        $this->catchUp('0');
        self::assertTrue($this->getResponseData()['hasMore'] ?? null);
        self::assertSame(\range(1, 1000), $this->getReturnedSequences());

        $this->catchUp('1000');
        self::assertFalse($this->getResponseData()['hasMore'] ?? null);
        self::assertSame([1001], $this->getReturnedSequences());
    }

    #[DataProvider('provideSequencesOutsideTheJournal')]
    public function testAsksForAFullResyncOutsideTheKeptJournal(string $lastKnownSequence): void
    {
        $this->recordOperations(5, 6);

        $this->catchUp($lastKnownSequence);

        self::assertResponseStatusCodeSame(410);
        self::assertResponseHeaderSame('content-type', 'application/problem+json');
        self::assertStringContainsString('resynchronisation complète', (string) \json_encode($this->getResponseData(), \JSON_UNESCAPED_UNICODE));
    }

    /**
     * @return iterable<string, array{string}>
     */
    public static function provideSequencesOutsideTheJournal(): iterable
    {
        yield 'appareil neuf, journal déjà purgé' => ['0'];
        yield 'appareil trop ancien' => ['3'];
        yield 'numéro que le serveur n’a jamais attribué' => ['7'];
    }

    #[DataProvider('provideSequencesBeforeAGap')]
    public function testAsksForAFullResyncWhenTheJournalHasAGap(string $lastKnownSequence): void
    {
        // La purge a gardé l’opération 2, isolée, et retiré la 3 et la 4.
        $this->recordOperations(2, 2);
        $this->recordOperations(5, 6);

        $this->catchUp($lastKnownSequence);

        self::assertResponseStatusCodeSame(410);
    }

    /**
     * @return iterable<string, array{string}>
     */
    public static function provideSequencesBeforeAGap(): iterable
    {
        yield 'juste avant l’opération isolée' => ['1'];
        yield 'à l’opération isolée' => ['2'];
        yield 'dans le trou' => ['3'];
    }

    public function testCatchesUpAfterAGapInTheJournal(): void
    {
        $this->recordOperations(2, 2);
        $this->recordOperations(5, 6);

        $this->catchUp('4');

        self::assertResponseStatusCodeSame(200);
        self::assertSame([5, 6], $this->getReturnedSequences());
    }

    #[DataProvider('provideInvalidQueryStrings')]
    public function testRejectsAnInvalidSequence(string $queryString): void
    {
        $this->requestOperations($queryString);

        self::assertResponseStatusCodeSame(422);
        self::assertResponseHeaderSame('content-type', 'application/problem+json');
    }

    /**
     * @return iterable<string, array{string}>
     */
    public static function provideInvalidQueryStrings(): iterable
    {
        yield 'absent' => [''];
        yield 'vide' => ['?since='];
        yield 'négatif' => ['?since=-1'];
        yield 'texte' => ['?since=abc'];
        yield 'décimal' => ['?since=1.5'];
        yield 'trop grand' => ['?since=99999999999999999999'];
        yield 'tableau' => ['?since[]=1'];
    }

    public function testRejectsACatchUpWithoutSession(): void
    {
        $this->plainToken = 'unknown-token';

        $this->catchUp('0');

        self::assertResponseStatusCodeSame(401);
    }

    /**
     * Écrit directement le journal, dont le début a pu être purgé. La
     * dernière opération est une suppression, les autres des modifications.
     */
    private function recordOperations(int $firstServerSequence, int $lastServerSequence): void
    {
        $entityManager = self::getContainer()->get(EntityManagerInterface::class);
        for ($serverSequence = $firstServerSequence; $serverSequence <= $lastServerSequence; ++$serverSequence) {
            $isDeletion = $serverSequence === $lastServerSequence;
            $entityManager->persist(new Operation(
                id: \sprintf('01JFZA%020d', $serverSequence),
                actionId: \sprintf('01JFZD%020d', $serverSequence),
                deviceId: self::DEVICE_ID,
                author: $this->alice,
                kind: $isDeletion ? OperationKind::DELETE : OperationKind::UPDATE,
                entityType: 'Item',
                entityId: self::ITEM_ID,
                field: $isDeletion ? null : 'label',
                value: $isDeletion ? null : '2 L lait',
                hlc: new Hlc(1734567890000 + $serverSequence, 0, self::DEVICE_ID),
                previousHlc: new Hlc(1734567890000, 0, self::DEVICE_ID),
                serverSequence: $serverSequence,
            ));
        }
        $entityManager->flush();
    }

    private function catchUp(string $lastKnownSequence): void
    {
        $this->requestOperations(\sprintf('?since=%s', $lastKnownSequence));
    }

    private function requestOperations(string $queryString): void
    {
        $this->client->request(
            'GET',
            \sprintf('/api/operations%s', $queryString),
            server: [
                'HTTP_ACCEPT' => 'application/json',
                'HTTP_AUTHORIZATION' => \sprintf('Bearer %s', $this->plainToken),
            ],
        );
    }

    /**
     * @return list<mixed>
     */
    private function getReturnedSequences(): array
    {
        $returnedOperations = $this->getResponseData()['operations'] ?? null;
        \assert(\is_array($returnedOperations));

        return \array_column($returnedOperations, 'serverSequence');
    }
}
