<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiResource;

/**
 * Accusé de réception d’une opération : l’appareil la retire de sa file
 * d’envoi et note son numéro de séquence.
 */
readonly class OperationReceipt
{
    public function __construct(
        public string $id,
        public int $serverSequence,
    ) {
    }
}
