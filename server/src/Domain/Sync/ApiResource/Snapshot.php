<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiResource;

use ApiPlatform\Metadata\ApiResource;
use ApiPlatform\Metadata\Get;
use App\Domain\Sync\ApiProvider\SnapshotProvider;

/**
 * État actuel de toutes les entités synchronisées : un appareil neuf, ou
 * trop ancien pour le journal conservé, en remplace son état local, puis
 * rattrape les opérations qui suivent lastServerSequence.
 */
#[ApiResource(
    operations: [
        new Get(
            uriTemplate: '/snapshot',
            // Une clé vide (checkedBy, checkedAt) reste présente, à null.
            normalizationContext: ['skip_null_values' => false],
            security: "is_granted('ROLE_USER')",
            name: 'api.sync.get_snapshot',
            provider: SnapshotProvider::class,
        ),
    ],
)]
readonly class Snapshot
{
    /**
     * @param int                        $lastServerSequence dernière opération comprise dans cet état
     * @param list<SnapshotShoppingList> $shoppingLists
     * @param list<SnapshotCategory>     $categories
     * @param list<SnapshotItem>         $items
     * @param list<SnapshotTombstone>    $tombstones
     */
    public function __construct(
        public int $lastServerSequence,
        public array $shoppingLists,
        public array $categories,
        public array $items,
        public array $tombstones,
    ) {
    }
}
