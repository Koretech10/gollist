<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\CommandHandler;

use App\Repository\User\UserRepository;
use App\Tests\Helper\RecordingHub;
use App\Tests\Helper\UserSessionTrait;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;
use Symfony\Component\Clock\Test\ClockSensitiveTrait;
use Symfony\Component\Mercure\HubInterface;

/**
 * Ce que reçoivent les appareils abonnés quand un lot passe par l’API.
 */
class PublishOperationBatchCommandHandlerTest extends WebTestCase
{
    use ClockSensitiveTrait;
    use UserSessionTrait;

    // 2026-12-23 10:00:00 UTC, l’heure du serveur pendant les tests.
    private const int NOW_MILLISECONDS = 1798020000000;
    private const string DEVICE_ID = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string LIST_ID = '01JFZ9A0000000000000000001';

    private string $plainToken;

    private string $aliceId;

    protected function setUp(): void
    {
        $this->client = self::createClient();
        self::mockTime('2026-12-23 10:00:00');
        $this->createUser('alice', 'secret-password');
        $this->plainToken = $this->openSession('alice', 'secret-password');
        $alice = self::getContainer()->get(UserRepository::class)->findOneBy(['username' => 'alice']);
        self::assertNotNull($alice);
        $this->aliceId = $alice->getId();
    }

    public function testPublishesTheBatchInOnePrivateMessageLikeTheCatchUp(): void
    {
        $this->pushOperations([$this->buildListCreation(1), $this->buildListRenaming(2)]);

        self::assertResponseStatusCodeSame(200);
        $publishedUpdates = $this->getHub()->getPublishedUpdates();
        self::assertCount(1, $publishedUpdates);
        self::assertSame(['/api/operations'], $publishedUpdates[0]->getTopics());
        self::assertSame('operations', $publishedUpdates[0]->getType());
        self::assertTrue($publishedUpdates[0]->isPrivate());

        $this->sendRequest('GET', '/api/operations?since=0');
        $publishedContent = \json_decode($publishedUpdates[0]->getData(), true, flags: \JSON_THROW_ON_ERROR);
        self::assertSame(['operations' => $this->getResponseData()['operations'] ?? null], $publishedContent);
    }

    public function testPublishesOnlyTheOperationsRecordedForTheFirstTime(): void
    {
        $this->pushOperations([$this->buildListCreation(1)]);

        $this->pushOperations([$this->buildListCreation(1), $this->buildListRenaming(2)]);
        $publishedUpdates = $this->getHub()->getPublishedUpdates();
        self::assertCount(1, $publishedUpdates);
        self::assertStringContainsString('01JFZA00000000000000000002', $publishedUpdates[0]->getData());
        self::assertStringNotContainsString('01JFZA00000000000000000001', $publishedUpdates[0]->getData());

        $this->pushOperations([$this->buildListCreation(1), $this->buildListRenaming(2)]);
        self::assertSame([], $this->getHub()->getPublishedUpdates());
    }

    public function testPublishesNothingFromARejectedBatch(): void
    {
        $this->pushOperations([$this->buildListCreation(1), ['id' => 'invalid'] + $this->buildListRenaming(2)]);

        self::assertResponseStatusCodeSame(422);
        self::assertSame([], $this->getHub()->getPublishedUpdates());
    }

    public function testAcknowledgesTheBatchWhenTheHubIsDown(): void
    {
        // Le même conteneur doit servir la requête, avec son hub en panne.
        $this->client->disableReboot();
        $this->getHub()->breakDown();

        $this->pushOperations([$this->buildListCreation(1)]);

        self::assertResponseStatusCodeSame(200);
        self::assertSame(
            ['operations' => [['id' => '01JFZA00000000000000000001', 'serverSequence' => 1]]],
            $this->getResponseData(),
        );
    }

    public function testPublishesAnOverwriteToItsRecipientOnly(): void
    {
        $this->pushOperations([$this->buildListCreation(1), $this->buildListRenaming(2)]);

        // Bob renomme la liste sans avoir vu le nom choisi par alice.
        $this->createUser('bob', 'secret-password');
        $bobToken = $this->openSession('bob', 'secret-password');
        $bob = self::getContainer()->get(UserRepository::class)->findOneBy(['username' => 'bob']);
        self::assertNotNull($bob);
        $aliceToken = $this->plainToken;
        $this->plainToken = $bobToken;
        $this->pushOperations([[
            ...$this->buildListRenaming(3),
            'author' => $bob->getId(),
            'value' => 'Marché',
            'previousHlc' => $this->buildHlc(1),
        ]]);

        $publishedUpdates = $this->getHub()->getPublishedUpdates();
        self::assertCount(2, $publishedUpdates);
        self::assertSame('operations', $publishedUpdates[0]->getType());
        self::assertSame('notifications', $publishedUpdates[1]->getType());
        self::assertSame([\sprintf('/api/users/%s/notifications', $this->aliceId)], $publishedUpdates[1]->getTopics());
        self::assertTrue($publishedUpdates[1]->isPrivate());

        $this->plainToken = $aliceToken;
        $this->sendRequest('GET', '/api/notifications');
        self::assertCount(1, (array) ($this->getResponseData()['notifications'] ?? []));
        self::assertSame($this->getResponseData(), \json_decode($publishedUpdates[1]->getData(), true, flags: \JSON_THROW_ON_ERROR));
    }

    private function getHub(): RecordingHub
    {
        $hub = self::getContainer()->get(HubInterface::class);
        self::assertInstanceOf(RecordingHub::class, $hub);

        return $hub;
    }

    /**
     * @param list<array<string, mixed>> $operations
     */
    private function pushOperations(array $operations): void
    {
        $this->sendRequest('POST', '/api/operations', \json_encode(['operations' => $operations], \JSON_THROW_ON_ERROR));
    }

    private function sendRequest(string $method, string $uri, ?string $content = null): void
    {
        $this->client->request(
            $method,
            $uri,
            server: [
                'CONTENT_TYPE' => 'application/json',
                'HTTP_ACCEPT' => 'application/json',
                'HTTP_AUTHORIZATION' => \sprintf('Bearer %s', $this->plainToken),
            ],
            content: $content,
        );
    }

    /**
     * @return array<string, mixed>
     */
    private function buildListCreation(int $operationNumber): array
    {
        return [
            ...$this->buildOperation($operationNumber),
            'kind' => 'create',
            'value' => ['name' => 'Courses d’été', 'isArchived' => false, 'position' => 'a0'],
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function buildListRenaming(int $operationNumber): array
    {
        return [
            ...$this->buildOperation($operationNumber),
            'kind' => 'update',
            'field' => 'name',
            'value' => 'Vacances',
            'previousHlc' => $this->buildHlc($operationNumber - 1),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function buildOperation(int $operationNumber): array
    {
        return [
            'id' => \sprintf('01JFZA%020d', $operationNumber),
            'actionId' => \sprintf('01JFZD%020d', $operationNumber),
            'deviceId' => self::DEVICE_ID,
            'author' => $this->aliceId,
            'entityType' => 'ShoppingList',
            'entityId' => self::LIST_ID,
            'hlc' => $this->buildHlc($operationNumber),
        ];
    }

    private function buildHlc(int $advanceMilliseconds): string
    {
        return \sprintf('%d-0000-%s', self::NOW_MILLISECONDS + $advanceMilliseconds, self::DEVICE_ID);
    }
}
