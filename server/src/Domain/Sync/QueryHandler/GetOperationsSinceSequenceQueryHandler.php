<?php

declare(strict_types=1);

namespace App\Domain\Sync\QueryHandler;

use App\Domain\Sync\ApiResource\OperationCatchUp;
use App\Domain\Sync\ApiResource\RecordedOperation;
use App\Domain\Sync\Exception\FullResyncRequiredException;
use App\Domain\Sync\Query\GetOperationsSinceSequenceQuery;
use App\Repository\Sync\OperationRepository;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;

#[AsMessageHandler]
readonly class GetOperationsSinceSequenceQueryHandler
{
    public function __construct(
        private OperationRepository $operationRepository,
    ) {
    }

    /**
     * @throws FullResyncRequiredException
     */
    public function __invoke(GetOperationsSinceSequenceQuery $query): OperationCatchUp
    {
        // Une opération de plus que la page dit s’il en reste.
        $operations = $this->operationRepository->findSinceSequence($query->lastKnownSequence, $query->maxOperationCount + 1);

        // Lu après les opérations : si une purge passe entre les deux,
        // l’appareil se resynchronise au lieu de sauter ce qu’elle a retiré.
        $firstServerSequence = $this->operationRepository->findFirstServerSequence();
        $lastServerSequence = $this->operationRepository->findLastServerSequence();
        // Au-delà du dernier numéro, l’appareil a connu un journal que le
        // serveur n’a plus, par exemple après la restauration d’une sauvegarde.
        if ($query->lastKnownSequence < $firstServerSequence - 1 || $query->lastKnownSequence > $lastServerSequence) {
            throw FullResyncRequiredException::forLastKnownSequence($query->lastKnownSequence);
        }

        $recordedOperations = [];
        foreach (\array_slice($operations, 0, $query->maxOperationCount) as $operation) {
            $recordedOperations[] = RecordedOperation::fromOperation($operation);
        }

        return new OperationCatchUp(
            operations: $recordedOperations,
            hasMore: \count($operations) > $query->maxOperationCount,
        );
    }
}
