<?php

declare(strict_types=1);

namespace App\Tests\Security;

use App\Domain\User\Command\CreateAccessTokenCommand;
use App\Domain\User\Command\CreateUserCommand;
use App\Domain\User\Entity\AccessToken;
use App\Domain\User\Entity\User;
use App\Domain\User\Enum\UserRole;
use App\Domain\User\Util\AccessTokenHasher;
use App\Repository\User\AccessTokenRepository;
use App\Repository\User\UserRepository;
use App\Security\AccessTokenHandler;
use Symfony\Bundle\FrameworkBundle\Test\KernelTestCase;
use Symfony\Component\Clock\MockClock;
use Symfony\Component\Clock\Test\ClockSensitiveTrait;
use Symfony\Component\Security\Core\Exception\CustomUserMessageAuthenticationException;

class AccessTokenHandlerTest extends KernelTestCase
{
    use ClockSensitiveTrait;

    private MockClock $clock;

    private string $plainToken;

    protected function setUp(): void
    {
        self::bootKernel();
        $clock = self::mockTime('2026-12-21 10:00:00');
        \assert($clock instanceof MockClock);
        $this->clock = $clock;

        $commandBus = self::getContainer()->get('command.bus');
        $commandBus->dispatch(new CreateUserCommand(
            username: 'alice',
            name: 'Alice Martin',
            plainPassword: 'secret-password',
            role: UserRole::ROLE_USER,
        ));
        $alice = self::getContainer()->get(UserRepository::class)->findOneBy(['username' => 'alice']);
        \assert($alice instanceof User);
        $this->plainToken = \str_repeat('a', 64);
        $commandBus->dispatch(new CreateAccessTokenCommand(userId: $alice->getId(), plainToken: $this->plainToken));
    }

    public function testAcceptsATokenUsedLessThanThirtyDaysAgo(): void
    {
        $this->clock->modify('+29 days 23 hours');

        $userBadge = $this->getAccessTokenHandler()->getUserBadgeFrom($this->plainToken);

        self::assertSame('alice', $userBadge->getUserIdentifier());
    }

    public function testRejectsATokenUnusedForThirtyDays(): void
    {
        $this->clock->modify('+30 days');

        try {
            $this->getAccessTokenHandler()->getUserBadgeFrom($this->plainToken);
        } catch (CustomUserMessageAuthenticationException $authenticationException) {
            self::assertSame('Jeton de session expiré après 30 jours sans usage.', $authenticationException->getMessageKey());

            return;
        }

        self::fail('Le jeton aurait dû être refusé comme expiré.');
    }

    public function testPostponesTheExpirationOfAUsedToken(): void
    {
        $this->clock->modify('+20 days');
        $this->getAccessTokenHandler()->getUserBadgeFrom($this->plainToken);
        $this->clock->modify('+20 days');

        $userBadge = $this->getAccessTokenHandler()->getUserBadgeFrom($this->plainToken);

        self::assertSame('alice', $userBadge->getUserIdentifier());
    }

    public function testRecordsTheUseAtMostOncePerDay(): void
    {
        $this->clock->modify('+23 hours');
        $this->getAccessTokenHandler()->getUserBadgeFrom($this->plainToken);
        self::assertEquals(new \DateTimeImmutable('2026-12-21 10:00:00'), $this->getStoredAccessToken()->getLastUsedAt());

        $this->clock->modify('+1 hour');
        $this->getAccessTokenHandler()->getUserBadgeFrom($this->plainToken);
        self::assertEquals(new \DateTimeImmutable('2026-12-22 10:00:00'), $this->getStoredAccessToken()->getLastUsedAt());
    }

    private function getAccessTokenHandler(): AccessTokenHandler
    {
        return new AccessTokenHandler(
            accessTokenRepository: self::getContainer()->get(AccessTokenRepository::class),
            accessTokenHasher: new AccessTokenHasher(),
            clock: $this->clock,
            commandBus: self::getContainer()->get('command.bus'),
        );
    }

    private function getStoredAccessToken(): AccessToken
    {
        $entityManager = self::getContainer()->get('doctrine.orm.entity_manager');
        // Relit la base : la date doit y avoir été enregistrée.
        $entityManager->clear();
        $storedAccessToken = self::getContainer()->get(AccessTokenRepository::class)->findOneBy([]);
        \assert($storedAccessToken instanceof AccessToken);

        return $storedAccessToken;
    }
}
