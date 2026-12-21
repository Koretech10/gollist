<?php

declare(strict_types=1);

namespace App\Tests\Helper;

use App\Domain\User\Command\CreateUserCommand;
use App\Domain\User\Enum\UserRole;
use Doctrine\DBAL\Connection;
use Symfony\Bundle\FrameworkBundle\KernelBrowser;

/**
 * Comptes et sessions pour les tests fonctionnels de l’API : un WebTestCase
 * qui l’utilise crée son client dans $this->client.
 */
trait UserSessionTrait
{
    private KernelBrowser $client;

    private function createUser(string $username, string $plainPassword): void
    {
        self::getContainer()->get('command.bus')->dispatch(new CreateUserCommand(
            username: $username,
            name: \sprintf('Compte %s', $username),
            plainPassword: $plainPassword,
            role: UserRole::ROLE_USER,
        ));
    }

    private function deactivateUser(string $username): void
    {
        self::getContainer()->get(Connection::class)->executeStatement(
            'UPDATE app_user SET is_active = false WHERE username = :username',
            ['username' => $username],
        );
        // Le compte chargé à sa création ne doit pas resservir tel quel.
        self::getContainer()->get('doctrine.orm.entity_manager')->clear();
    }

    private function logIn(string $username, string $password): void
    {
        $this->client->request(
            'POST',
            '/api/login',
            server: ['CONTENT_TYPE' => 'application/json', 'HTTP_ACCEPT' => 'application/json'],
            content: \json_encode(['username' => $username, 'password' => $password], \JSON_THROW_ON_ERROR),
        );
    }

    /**
     * Se connecte et renvoie le jeton de session en clair.
     */
    private function openSession(string $username, string $password): string
    {
        $this->logIn($username, $password);
        $plainToken = $this->getResponseData()['token'] ?? null;
        \assert(\is_string($plainToken));

        return $plainToken;
    }

    /**
     * @return array<mixed>
     */
    private function getResponseData(): array
    {
        $responseData = \json_decode((string) $this->client->getResponse()->getContent(), true, flags: \JSON_THROW_ON_ERROR);
        \assert(\is_array($responseData));

        return $responseData;
    }
}
