<?php

declare(strict_types=1);

namespace App\Tests\Security;

use App\Domain\User\Entity\AccessToken;
use App\Domain\User\Entity\User;
use App\Repository\User\AccessTokenRepository;
use App\Repository\User\UserRepository;
use App\Tests\Helper\UserSessionTrait;
use PHPUnit\Framework\Attributes\DataProvider;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;

class LogInSuccessHandlerTest extends WebTestCase
{
    use UserSessionTrait;

    protected function setUp(): void
    {
        $this->client = self::createClient();
        $this->createUser('alice', 'secret-password');
    }

    public function testReturnsATokenStoredOnlyAsAHash(): void
    {
        $this->logIn('alice', 'secret-password');

        self::assertResponseStatusCodeSame(200);
        $plainToken = $this->getResponseData()['token'] ?? null;
        self::assertIsString($plainToken);
        self::assertMatchesRegularExpression('/^[0-9a-f]{64}$/', $plainToken);

        $storedAccessToken = self::getContainer()->get(AccessTokenRepository::class)->findOneBy(['tokenHash' => \hash('sha256', $plainToken)]);
        self::assertInstanceOf(AccessToken::class, $storedAccessToken);
        self::assertSame('alice', $storedAccessToken->getUser()->getUsername());
    }

    /**
     * L’appareil signe ses opérations avec cet identifiant.
     */
    public function testReturnsTheLoggedInUser(): void
    {
        $this->logIn('alice', 'secret-password');

        $storedUser = self::getContainer()->get(UserRepository::class)->findOneBy(['username' => 'alice']);
        self::assertInstanceOf(User::class, $storedUser);
        self::assertSame(
            ['id' => $storedUser->getId(), 'name' => 'Compte alice'],
            $this->getResponseData()['user'] ?? null,
        );
    }

    public function testGivesADifferentTokenToEachLogIn(): void
    {
        $firstToken = $this->openSession('alice', 'secret-password');
        $secondToken = $this->openSession('alice', 'secret-password');

        self::assertNotSame($firstToken, $secondToken);
    }

    #[DataProvider('provideInvalidCredentials')]
    public function testRejectsInvalidCredentials(string $username, string $password): void
    {
        $this->logIn($username, $password);

        self::assertResponseStatusCodeSame(401);
        self::assertResponseHeaderSame('content-type', 'application/problem+json');
        self::assertSame('Identifiant ou mot de passe incorrect.', $this->getResponseData()['detail'] ?? null);
    }

    /**
     * @return iterable<string, array{string, string}>
     */
    public static function provideInvalidCredentials(): iterable
    {
        yield 'mauvais mot de passe' => ['alice', 'wrong-password'];
        yield 'identifiant inconnu' => ['bob', 'secret-password'];
        yield 'mot de passe vide' => ['alice', ''];
    }

    public function testRejectsAnInactiveAccountEvenWithTheRightPassword(): void
    {
        $this->deactivateUser('alice');

        $this->logIn('alice', 'secret-password');

        self::assertResponseStatusCodeSame(401);
        self::assertSame('Ce compte est désactivé.', $this->getResponseData()['detail'] ?? null);
    }
}
