<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiProvider;

use ApiPlatform\Metadata\Operation as ApiPlatformOperation;
use ApiPlatform\State\ProviderInterface;
use App\Domain\Sync\ApiResource\OperationCatchUp;
use App\Domain\Sync\Query\GetOperationsSinceSequenceQuery;
use App\Messenger\QueryBusTrait;
use Symfony\Component\DependencyInjection\Attribute\Target;
use Symfony\Component\Messenger\MessageBusInterface;

/**
 * @implements ProviderInterface<OperationCatchUp>
 */
readonly class OperationCatchUpProvider implements ProviderInterface
{
    use QueryBusTrait;

    /** Borne la mémoire du serveur et la taille d’une réponse. */
    private const int MAX_OPERATION_COUNT = 1000;

    public function __construct(
        #[Target('query.bus')]
        private MessageBusInterface $queryBus,
    ) {
    }

    public function provide(ApiPlatformOperation $operation, array $uriVariables = [], array $context = []): OperationCatchUp
    {
        $since = $operation->getParameters()?->get('since')?->getValue();
        \assert(\is_string($since) || \is_int($since));

        $operationCatchUp = $this->query(new GetOperationsSinceSequenceQuery(
            lastKnownSequence: (int) $since,
            maxOperationCount: self::MAX_OPERATION_COUNT,
        ));
        \assert($operationCatchUp instanceof OperationCatchUp);

        return $operationCatchUp;
    }
}
