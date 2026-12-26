<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiResource;

use App\Domain\ShoppingList\Entity\Category;

/**
 * Une catégorie de l’instantané, avec le HLC de chaque champ synchronisé.
 */
readonly class SnapshotCategory
{
    public function __construct(
        public string $id,
        public string $shoppingList,
        public string $name,
        public string $nameHlc,
        public string $position,
        public string $positionHlc,
        public bool $isDefault,
    ) {
    }

    public static function fromCategory(Category $category): self
    {
        return new self(
            id: $category->getId(),
            shoppingList: $category->getShoppingList()->getId(),
            name: $category->getName(),
            nameHlc: (string) $category->getNameHlc(),
            position: $category->getPosition(),
            positionHlc: (string) $category->getPositionHlc(),
            isDefault: $category->isDefault(),
        );
    }
}
