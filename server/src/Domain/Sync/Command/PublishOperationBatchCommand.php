<?php

declare(strict_types=1);

namespace App\Domain\Sync\Command;

use Symfony\Component\Validator\Constraints\NotBlank;

/**
 * Diffuse par Mercure des opérations déjà enregistrées.
 */
readonly class PublishOperationBatchCommand
{
    /**
     * @param list<string> $operationIds
     */
    public function __construct(
        #[NotBlank(message: 'Il faut au moins une opération à diffuser.')]
        public array $operationIds,
    ) {
    }
}
