<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\ApiResource;

use App\Domain\Sync\Entity\Notification;
use App\Domain\Sync\Entity\Operation;
use App\Domain\Sync\Enum\OperationKind;
use App\Domain\Sync\ValueObject\Hlc;
use App\Domain\User\Entity\User;
use App\Repository\User\UserRepository;
use App\Tests\Helper\UserSessionTrait;
use Doctrine\DBAL\Connection;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;

class UnreadNotificationsTest extends WebTestCase
{
    use UserSessionTrait;

    private const string DEVICE_ID = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string NOTIFICATION_ID = '01JFZN00000000000000000001';

    protected function setUp(): void
    {
        $this->client = self::createClient();
        $this->createUser('alice', 'secret-password');
        $this->createUser('bob', 'secret-password');
    }

    public function testReturnsBothOperationsToTheRecipientOnly(): void
    {
        $this->createNotificationForAlice();

        $this->requestNotifications('alice');

        self::assertResponseStatusCodeSame(200);
        self::assertSame(
            ['notifications' => [[
                'id' => self::NOTIFICATION_ID,
                'overwrittenOperation' => $this->buildExpectedOperation(1, 'alice', 'lait'),
                'winningOperation' => $this->buildExpectedOperation(2, 'bob', '2 L lait'),
            ]]],
            $this->getResponseData(),
        );

        $this->requestNotifications('bob');
        self::assertSame(['notifications' => []], $this->getResponseData());
    }

    public function testLeavesOutTheNotificationsAlreadyRead(): void
    {
        $this->createNotificationForAlice();
        self::getContainer()->get(Connection::class)->executeStatement('UPDATE notification SET is_read = true');

        $this->requestNotifications('alice');

        self::assertSame(['notifications' => []], $this->getResponseData());
    }

    public function testRejectsARequestWithoutSession(): void
    {
        $this->client->request('GET', '/api/notifications', server: ['HTTP_ACCEPT' => 'application/json']);

        self::assertResponseStatusCodeSame(401);
    }

    private function createNotificationForAlice(): void
    {
        $overwrittenOperation = $this->buildOperation(1, 'alice', 'lait');
        $winningOperation = $this->buildOperation(2, 'bob', '2 L lait');
        $entityManager = self::getContainer()->get(EntityManagerInterface::class);
        $entityManager->persist($overwrittenOperation);
        $entityManager->persist($winningOperation);
        $entityManager->persist(new Notification(self::NOTIFICATION_ID, $overwrittenOperation, $winningOperation));
        $entityManager->flush();
    }

    private function buildOperation(int $serverSequence, string $username, string $label): Operation
    {
        return new Operation(
            id: \sprintf('01JFZA%020d', $serverSequence),
            actionId: \sprintf('01JFZD%020d', $serverSequence),
            deviceId: self::DEVICE_ID,
            author: $this->getUser($username),
            kind: OperationKind::UPDATE,
            entityType: 'Item',
            entityId: '01JFZ9B0000000000000000001',
            field: 'label',
            value: $label,
            hlc: new Hlc(1734567890000 + $serverSequence, 0, self::DEVICE_ID),
            previousHlc: new Hlc(1734567890000, 0, self::DEVICE_ID),
            serverSequence: $serverSequence,
        );
    }

    /**
     * @return array<string, mixed>
     */
    private function buildExpectedOperation(int $serverSequence, string $username, string $label): array
    {
        return [
            'id' => \sprintf('01JFZA%020d', $serverSequence),
            'actionId' => \sprintf('01JFZD%020d', $serverSequence),
            'deviceId' => self::DEVICE_ID,
            'author' => $this->getUser($username)->getId(),
            'kind' => 'update',
            'entityType' => 'Item',
            'entityId' => '01JFZ9B0000000000000000001',
            'field' => 'label',
            'value' => $label,
            'hlc' => \sprintf('%d-0000-%s', 1734567890000 + $serverSequence, self::DEVICE_ID),
            'previousHlc' => \sprintf('1734567890000-0000-%s', self::DEVICE_ID),
            'serverSequence' => $serverSequence,
        ];
    }

    private function getUser(string $username): User
    {
        $user = self::getContainer()->get(UserRepository::class)->findOneBy(['username' => $username]);
        self::assertNotNull($user);

        return $user;
    }

    private function requestNotifications(string $username): void
    {
        $plainToken = $this->openSession($username, 'secret-password');
        $this->client->request(
            'GET',
            '/api/notifications',
            server: ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => \sprintf('Bearer %s', $plainToken)],
        );
    }
}
