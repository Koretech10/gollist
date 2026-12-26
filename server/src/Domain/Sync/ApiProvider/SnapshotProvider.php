<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiProvider;

use ApiPlatform\Metadata\Operation as ApiPlatformOperation;
use ApiPlatform\State\ProviderInterface;
use App\Domain\Sync\ApiResource\Snapshot;
use App\Domain\Sync\Query\GetSnapshotQuery;
use App\Messenger\QueryBusTrait;
use Symfony\Component\DependencyInjection\Attribute\Target;
use Symfony\Component\Messenger\MessageBusInterface;

/**
 * @implements ProviderInterface<Snapshot>
 */
readonly class SnapshotProvider implements ProviderInterface
{
    use QueryBusTrait;

    public function __construct(
        #[Target('query.bus')]
        private MessageBusInterface $queryBus,
    ) {
    }

    public function provide(ApiPlatformOperation $operation, array $uriVariables = [], array $context = []): Snapshot
    {
        $snapshot = $this->query(new GetSnapshotQuery());
        \assert($snapshot instanceof Snapshot);

        return $snapshot;
    }
}
