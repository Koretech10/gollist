<?php

declare(strict_types=1);

namespace App\Domain\Core\ApiProvider;

use ApiPlatform\Metadata\Operation;
use ApiPlatform\State\ProviderInterface;
use App\Domain\Core\ApiResource\Health;
use Doctrine\DBAL\Connection;
use Doctrine\DBAL\Exception as DbalException;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;

/**
 * @implements ProviderInterface<Health>
 */
readonly class HealthProvider implements ProviderInterface
{
    public function __construct(
        private Connection $connection,
    ) {
    }

    public function provide(Operation $operation, array $uriVariables = [], array $context = []): Health
    {
        try {
            $this->connection->executeQuery('SELECT 1');
        } catch (DbalException $databaseException) {
            throw new ServiceUnavailableHttpException(message: 'La base de données est injoignable.', previous: $databaseException);
        }

        return new Health(status: Health::STATUS_OK);
    }
}
