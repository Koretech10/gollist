<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiResource;

use App\Domain\Sync\Entity\Notification;

/**
 * Un écrasement à signaler à son destinataire (F08). Les deux opérations
 * sont complètes : l’appareil qui affiche la notification ne garde pas le
 * journal et peut ne pas être celui qui a perdu la modification.
 */
readonly class OverwriteNotification
{
    public function __construct(
        public string $id,
        public RecordedOperation $overwrittenOperation,
        public RecordedOperation $winningOperation,
    ) {
    }

    public static function fromNotification(Notification $notification): self
    {
        return new self(
            id: $notification->getId(),
            overwrittenOperation: RecordedOperation::fromOperation($notification->getOverwrittenOperation()),
            winningOperation: RecordedOperation::fromOperation($notification->getWinningOperation()),
        );
    }
}
