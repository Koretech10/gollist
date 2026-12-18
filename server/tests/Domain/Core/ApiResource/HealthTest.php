<?php

declare(strict_types=1);

namespace App\Tests\Domain\Core\ApiResource;

use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;

class HealthTest extends WebTestCase
{
    public function testReportsOkWhenTheDatabaseIsReachable(): void
    {
        $client = self::createClient();

        $client->request('GET', '/api/health', server: ['HTTP_ACCEPT' => 'application/json']);

        self::assertResponseIsSuccessful();
        self::assertResponseHeaderSame('content-type', 'application/json');
        self::assertSame('{"status":"ok"}', $client->getResponse()->getContent());
    }
}
