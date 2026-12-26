<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiResource;

/**
 * Une entité supprimée de l’instantané : sans elle, une création reçue
 * ensuite ferait réapparaître l’entité sur l’appareil.
 */
readonly class SnapshotTombstone
{
    public function __construct(
        public string $entityType,
        public string $entityId,
        public string $deletedHlc,
    ) {
    }
}
