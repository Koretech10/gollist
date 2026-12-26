<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiResource;

use App\Domain\ShoppingList\Entity\Item;

/**
 * Un article de l’instantané, avec le HLC de chaque champ synchronisé. Sa
 * liste ou sa catégorie a pu être supprimée : elle figure alors parmi les
 * pierres tombales.
 */
readonly class SnapshotItem
{
    public function __construct(
        public string $id,
        public string $shoppingList,
        public string $category,
        public string $categoryHlc,
        public string $label,
        public string $labelHlc,
        public bool $isChecked,
        public string $isCheckedHlc,
        public ?string $checkedBy,
        public ?\DateTimeImmutable $checkedAt,
        public string $updatedBy,
        public string $position,
        public string $positionHlc,
    ) {
    }

    public static function fromItem(Item $item): self
    {
        return new self(
            id: $item->getId(),
            shoppingList: $item->getShoppingList()->getId(),
            category: $item->getCategory()->getId(),
            categoryHlc: (string) $item->getCategoryHlc(),
            label: $item->getLabel(),
            labelHlc: (string) $item->getLabelHlc(),
            isChecked: $item->isChecked(),
            isCheckedHlc: (string) $item->getIsCheckedHlc(),
            checkedBy: $item->getCheckedBy()?->getId(),
            checkedAt: $item->getCheckedAt(),
            updatedBy: $item->getUpdatedBy()->getId(),
            position: $item->getPosition(),
            positionHlc: (string) $item->getPositionHlc(),
        );
    }
}
