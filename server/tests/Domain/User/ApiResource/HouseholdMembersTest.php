<?php

declare(strict_types=1);

namespace App\Tests\Domain\User\ApiResource;

use App\Repository\User\UserRepository;
use App\Tests\Helper\UserSessionTrait;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;

class HouseholdMembersTest extends WebTestCase
{
    use UserSessionTrait;

    protected function setUp(): void
    {
        $this->client = self::createClient();
        $this->createUser('alice', 'secret-password');
        $this->createUser('bob', 'secret-password');
    }

    public function testReturnsOnlyTheIdAndNameOfEveryAccount(): void
    {
        $this->deactivateUser('bob');
        $expectedUsers = [];
        foreach (self::getContainer()->get(UserRepository::class)->findBy([], ['id' => 'ASC']) as $user) {
            $expectedUsers[] = ['id' => $user->getId(), 'name' => $user->getName()];
        }
        self::assertCount(2, $expectedUsers);

        $plainToken = $this->openSession('alice', 'secret-password');
        $this->client->request(
            'GET',
            '/api/users',
            server: ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => \sprintf('Bearer %s', $plainToken)],
        );

        self::assertResponseStatusCodeSame(200);
        self::assertSame(['users' => $expectedUsers], $this->getResponseData());
    }

    public function testRejectsARequestWithoutSession(): void
    {
        $this->client->request('GET', '/api/users', server: ['HTTP_ACCEPT' => 'application/json']);

        self::assertResponseStatusCodeSame(401);
    }
}
