<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiResource;

use App\Domain\Sync\Entity\Operation;

/**
 * Une opération du journal, au format de son envoi (OperationInput), avec
 * le numéro de séquence que le serveur lui a donné.
 */
readonly class RecordedOperation
{
    public function __construct(
        public string $id,
        public string $actionId,
        public string $deviceId,
        public string $author,
        public string $kind,
        public string $entityType,
        public string $entityId,
        public ?string $field,
        public mixed $value,
        public string $hlc,
        public ?string $previousHlc,
        public int $serverSequence,
    ) {
    }

    public static function fromOperation(Operation $operation): self
    {
        $previousHlc = $operation->getPreviousHlc();

        return new self(
            id: $operation->getId(),
            actionId: $operation->getActionId(),
            deviceId: $operation->getDeviceId(),
            author: $operation->getAuthor()->getId(),
            kind: $operation->getKind()->value,
            entityType: $operation->getEntityType(),
            entityId: $operation->getEntityId(),
            field: $operation->getField(),
            value: $operation->getValue(),
            hlc: (string) $operation->getHlc(),
            previousHlc: null === $previousHlc ? null : (string) $previousHlc,
            serverSequence: $operation->getServerSequence(),
        );
    }
}
