<?php

declare(strict_types=1);

namespace App\Domain\Sync\Query;

/**
 * Accusés de réception d’un lot d’opérations enregistré.
 */
readonly class GetOperationBatchReceiptQuery
{
    /**
     * @param list<string> $operationIds dans l’ordre du lot
     */
    public function __construct(
        public array $operationIds,
    ) {
    }
}
