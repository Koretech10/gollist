<?php

declare(strict_types=1);

namespace App\Domain\Sync\QueryHandler;

use App\Domain\Sync\ApiResource\OperationBatchReceipt;
use App\Domain\Sync\ApiResource\OperationReceipt;
use App\Domain\Sync\Query\GetOperationBatchReceiptQuery;
use App\Repository\Sync\OperationRepository;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;

#[AsMessageHandler]
readonly class GetOperationBatchReceiptQueryHandler
{
    public function __construct(
        private OperationRepository $operationRepository,
    ) {
    }

    public function __invoke(GetOperationBatchReceiptQuery $query): OperationBatchReceipt
    {
        $serverSequences = [];
        foreach ($this->operationRepository->findByIds($query->operationIds) as $recordedOperation) {
            $serverSequences[$recordedOperation->getId()] = $recordedOperation->getServerSequence();
        }

        $operationReceipts = [];
        // Une opération envoyée deux fois dans le lot n’a qu’un accusé.
        foreach (\array_values(\array_unique($query->operationIds)) as $operationId) {
            if (isset($serverSequences[$operationId])) {
                $operationReceipts[] = new OperationReceipt(id: $operationId, serverSequence: $serverSequences[$operationId]);
            }
        }

        return new OperationBatchReceipt(operations: $operationReceipts);
    }
}
