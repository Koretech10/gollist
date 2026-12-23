<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiResource;

use ApiPlatform\Metadata\ApiResource;
use ApiPlatform\Metadata\Post;
use App\Domain\Sync\ApiProcessor\PushOperationBatchProcessor;
use App\Domain\Sync\DTO\OperationBatchInput;

/**
 * Réponse à l’envoi d’un lot d’opérations : un accusé par opération, y
 * compris pour celles que le serveur connaissait déjà.
 */
#[ApiResource(
    operations: [
        new Post(
            uriTemplate: '/operations',
            status: 200,
            security: "is_granted('ROLE_USER')",
            input: OperationBatchInput::class,
            processor: PushOperationBatchProcessor::class,
            name: 'api.sync.push_operations',
        ),
    ],
)]
readonly class OperationBatchReceipt
{
    /**
     * @param list<OperationReceipt> $operations dans l’ordre du lot
     */
    public function __construct(
        public array $operations,
    ) {
    }
}
