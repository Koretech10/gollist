<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiResource;

use App\Domain\ShoppingList\Entity\ShoppingList;

/**
 * Une liste de l’instantané, avec le HLC de chaque champ synchronisé.
 */
readonly class SnapshotShoppingList
{
    public function __construct(
        public string $id,
        public string $name,
        public string $nameHlc,
        public bool $isArchived,
        public string $isArchivedHlc,
        public string $position,
        public string $positionHlc,
    ) {
    }

    public static function fromShoppingList(ShoppingList $shoppingList): self
    {
        return new self(
            id: $shoppingList->getId(),
            name: $shoppingList->getName(),
            nameHlc: (string) $shoppingList->getNameHlc(),
            isArchived: $shoppingList->isArchived(),
            isArchivedHlc: (string) $shoppingList->getIsArchivedHlc(),
            position: $shoppingList->getPosition(),
            positionHlc: (string) $shoppingList->getPositionHlc(),
        );
    }
}
