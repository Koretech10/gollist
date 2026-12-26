<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\ApiResource;

use App\Repository\User\UserRepository;
use App\Tests\Helper\UserSessionTrait;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;
use Symfony\Component\Clock\Test\ClockSensitiveTrait;

class SubscriptionTokenTest extends WebTestCase
{
    use ClockSensitiveTrait;
    use UserSessionTrait;

    protected function setUp(): void
    {
        self::mockTime('2026-12-26 10:00:00');
        $this->client = self::createClient();
        $this->createUser('alice', 'secret-password');
    }

    public function testGrantsTheSubscriptionToTheTopicsOfTheUserForTenMinutes(): void
    {
        $plainToken = $this->openSession('alice', 'secret-password');
        $alice = self::getContainer()->get(UserRepository::class)->findOneBy(['username' => 'alice']);
        self::assertNotNull($alice);
        $expectedTopics = ['/api/operations', \sprintf('/api/users/%s/notifications', $alice->getId())];

        $this->requestSubscriptionToken($plainToken);

        self::assertResponseStatusCodeSame(200);
        $responseData = $this->getResponseData();
        self::assertSame(['token', 'expiresAt', 'topics'], \array_keys($responseData));
        self::assertSame('2026-12-26T10:10:00+00:00', $responseData['expiresAt']);
        self::assertSame($expectedTopics, $responseData['topics']);

        $claims = $this->readClaims($responseData['token']);
        self::assertSame(
            [[
                'type' => 'https://mercure.rocks/authorization-detail',
                'actions' => ['subscribe'],
                'topics' => [['match' => $expectedTopics[0]], ['match' => $expectedTopics[1]]],
            ]],
            $claims['authorization_details'] ?? null,
        );
        self::assertEquals((new \DateTimeImmutable('2026-12-26 10:10:00'))->getTimestamp(), $claims['exp'] ?? null);
    }

    public function testRejectsARequestWithoutSession(): void
    {
        $this->requestSubscriptionToken('unknown-token');

        self::assertResponseStatusCodeSame(401);
    }

    public function testRejectsADeactivatedUser(): void
    {
        $plainToken = $this->openSession('alice', 'secret-password');
        $this->deactivateUser('alice');

        $this->requestSubscriptionToken($plainToken);

        self::assertResponseStatusCodeSame(401);
    }

    private function requestSubscriptionToken(string $plainToken): void
    {
        $this->client->request(
            'GET',
            '/api/subscription-token',
            server: [
                'HTTP_ACCEPT' => 'application/json',
                'HTTP_AUTHORIZATION' => \sprintf('Bearer %s', $plainToken),
            ],
        );
    }

    /**
     * @return array<mixed>
     */
    private function readClaims(mixed $subscriptionToken): array
    {
        \assert(\is_string($subscriptionToken));
        $encodedClaims = \explode('.', $subscriptionToken)[1] ?? '';
        $claims = \json_decode((string) \base64_decode(\strtr($encodedClaims, '-_', '+/'), true), true, flags: \JSON_THROW_ON_ERROR);
        \assert(\is_array($claims));

        return $claims;
    }
}
