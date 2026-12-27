<?php

declare(strict_types=1);

namespace App\Tests\EventListener\Sync;

use App\Domain\Sync\Util\ProtocolVersion;
use App\Repository\Sync\OperationRepository;
use App\Repository\User\UserRepository;
use App\Tests\Helper\UserSessionTrait;
use PHPUnit\Framework\Attributes\DataProvider;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;

class ProtocolVersionListenerTest extends WebTestCase
{
    use UserSessionTrait;

    private const int OUTDATED_VERSION = ProtocolVersion::CURRENT - 1;

    private string $plainToken;

    protected function setUp(): void
    {
        $this->client = self::createClient();
        $this->createUser('alice', 'secret-password');
        $this->plainToken = $this->openSession('alice', 'secret-password');
    }

    /**
     * @return iterable<string, array{string, string}>
     */
    public static function provideSyncRequests(): iterable
    {
        yield 'envoi' => ['POST', '/api/operations'];
        yield 'rattrapage' => ['GET', '/api/operations?since=0'];
        yield 'instantané' => ['GET', '/api/snapshot'];
        yield 'notifications' => ['GET', '/api/notifications'];
        yield 'jeton d’abonnement' => ['GET', '/api/subscription-token'];
    }

    #[DataProvider('provideSyncRequests')]
    public function testRefusesEverySyncRequestOfAnOutdatedApplication(string $method, string $uri): void
    {
        $this->requestWithVersion($method, $uri, (string) self::OUTDATED_VERSION);

        self::assertResponseStatusCodeSame(426);
        self::assertResponseHeaderSame('Content-Type', 'application/problem+json');
    }

    public function testRecordsNothingFromAnOutdatedApplication(): void
    {
        $alice = self::getContainer()->get(UserRepository::class)->findOneBy(['username' => 'alice']);
        self::assertNotNull($alice);
        $deviceId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
        $content = \json_encode(['operations' => [[
            'id' => '01JFZA00000000000000000001',
            'actionId' => '01JFZD00000000000000000001',
            'deviceId' => $deviceId,
            'author' => $alice->getId(),
            'kind' => 'create',
            'entityType' => 'ShoppingList',
            'entityId' => '01JFZ9A0000000000000000001',
            'value' => ['name' => 'Courses', 'isArchived' => false, 'position' => 'a0'],
            'hlc' => \sprintf('1734567890000-0000-%s', $deviceId),
        ]]], \JSON_THROW_ON_ERROR);

        $this->requestWithVersion('POST', '/api/operations', (string) self::OUTDATED_VERSION, $content);
        self::assertResponseStatusCodeSame(426);
        self::assertSame(0, self::getContainer()->get(OperationRepository::class)->count());

        // La même requête passe une fois l’application à jour.
        $this->requestWithVersion('POST', '/api/operations', (string) ProtocolVersion::CURRENT, $content);
        self::assertResponseStatusCodeSame(200);
        self::assertSame(1, self::getContainer()->get(OperationRepository::class)->count());
    }

    /**
     * @return iterable<string, array{?string, int}>
     */
    public static function provideAnnouncedVersions(): iterable
    {
        yield 'version du serveur' => [(string) ProtocolVersion::CURRENT, 200];
        yield 'application plus récente que le serveur' => [(string) (ProtocolVersion::CURRENT + 1), 200];
        // Devient 426 dès que ProtocolVersion::CURRENT passe à 2.
        yield 'première application, sans en-tête' => [null, 200];
        yield 'valeur illisible' => ['récente', 400];
    }

    #[DataProvider('provideAnnouncedVersions')]
    public function testComparesTheAnnouncedVersion(?string $announcedVersion, int $expectedStatusCode): void
    {
        $this->requestWithVersion('GET', '/api/operations?since=0', $announcedVersion);

        self::assertResponseStatusCodeSame($expectedStatusCode);
    }

    public function testKeepsRefusingAnUnknownSessionFirst(): void
    {
        $this->plainToken = 'unknown-token';

        $this->requestWithVersion('GET', '/api/operations?since=0', (string) self::OUTDATED_VERSION);

        self::assertResponseStatusCodeSame(401);
    }

    private function requestWithVersion(string $method, string $uri, ?string $announcedVersion, string $content = ''): void
    {
        $server = [
            'CONTENT_TYPE' => 'application/json',
            'HTTP_ACCEPT' => 'application/json',
            'HTTP_AUTHORIZATION' => \sprintf('Bearer %s', $this->plainToken),
        ];
        if (null !== $announcedVersion) {
            $server['HTTP_GOLLIST_PROTOCOL_VERSION'] = $announcedVersion;
        }

        $this->client->request($method, $uri, server: $server, content: $content);
    }
}
