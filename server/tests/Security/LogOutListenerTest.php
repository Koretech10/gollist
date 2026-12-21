<?php

declare(strict_types=1);

namespace App\Tests\Security;

use App\Tests\Helper\UserSessionTrait;
use PHPUnit\Framework\Attributes\DataProvider;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;

class LogOutListenerTest extends WebTestCase
{
    use UserSessionTrait;

    protected function setUp(): void
    {
        $this->client = self::createClient();
        $this->createUser('alice', 'secret-password');
    }

    public function testLogsOutByRevokingTheTokenOfTheRequest(): void
    {
        $plainToken = $this->openSession('alice', 'secret-password');

        $this->logOut($plainToken);
        self::assertResponseStatusCodeSame(204);

        $this->logOut($plainToken);
        self::assertResponseStatusCodeSame(401);
    }

    public function testKeepsTheOtherSessionsOfTheAccountOnLogOut(): void
    {
        $firstToken = $this->openSession('alice', 'secret-password');
        $secondToken = $this->openSession('alice', 'secret-password');

        $this->logOut($firstToken);
        $this->logOut($secondToken);

        self::assertResponseStatusCodeSame(204);
    }

    #[DataProvider('provideUnauthenticatedHeaders')]
    public function testRejectsARequestWithoutAValidToken(?string $authorizationHeader): void
    {
        $this->client->request(
            'POST',
            '/api/logout',
            server: null === $authorizationHeader
                ? ['HTTP_ACCEPT' => 'application/json']
                : ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => $authorizationHeader],
        );

        self::assertResponseStatusCodeSame(401);
        self::assertResponseHeaderSame('content-type', 'application/problem+json');
    }

    /**
     * @return iterable<string, array{?string}>
     */
    public static function provideUnauthenticatedHeaders(): iterable
    {
        yield 'sans en-tête Authorization' => [null];
        yield 'jeton inconnu' => [\sprintf('Bearer %s', \str_repeat('0', 64))];
    }

    public function testRejectsTheTokenOfAnAccountDeactivatedSinceLogIn(): void
    {
        $plainToken = $this->openSession('alice', 'secret-password');
        $this->deactivateUser('alice');

        $this->logOut($plainToken);

        self::assertResponseStatusCodeSame(401);
        self::assertSame('Ce compte est désactivé.', $this->getResponseData()['detail'] ?? null);
    }

    private function logOut(string $plainToken): void
    {
        $this->client->request(
            'POST',
            '/api/logout',
            server: [
                'HTTP_ACCEPT' => 'application/json',
                'HTTP_AUTHORIZATION' => \sprintf('Bearer %s', $plainToken),
            ],
        );
    }
}
