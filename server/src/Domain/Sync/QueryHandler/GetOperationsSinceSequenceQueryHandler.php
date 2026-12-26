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
        // L’ordre des lectures compte : un lot enregistré après la première
        // ne fausse pas le compte, et une purge qui passe avant la dernière
        // y laisse un manque.
        $lastServerSequence = $this->operationRepository->findLastServerSequence();
        // Une opération de plus que la page dit s’il en reste.
        $operations = $this->operationRepository->findSinceSequence($query->lastKnownSequence, $query->maxOperationCount + 1);
        $keptOperationCount = $this->operationRepository->countInSequenceRange($query->lastKnownSequence, $lastServerSequence);

        // Les numéros sont attribués sans trou : s’il manque une opération
        // entre l’appareil et la fin du journal, la purge l’a retirée, même
        // si elle en a gardé de plus anciennes. L’écart est négatif quand
        // l’appareil a connu un journal que le serveur n’a plus, par exemple
        // après la restauration d’une sauvegarde.
        if ($keptOperationCount !== $lastServerSequence - $query->lastKnownSequence) {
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
