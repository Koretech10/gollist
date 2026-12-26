<?php

declare(strict_types=1);

namespace App\Domain\Sync\Query;

/**
 * Opérations du journal qui suivent un numéro de séquence.
 */
readonly class GetOperationsSinceSequenceQuery
{
    /**
     * @param int $lastKnownSequence dernier numéro connu de l’appareil, 0
     *                               s’il n’en connaît aucun
     */
    public function __construct(
        public int $lastKnownSequence,
        public int $maxOperationCount,
    ) {
    }
}
