<?php

declare(strict_types=1);

namespace App\Domain\Sync\Util;

use App\Domain\ShoppingList\Entity\Category;
use App\Domain\ShoppingList\Entity\Item;
use App\Domain\ShoppingList\Entity\ShoppingList;
use App\Domain\Sync\Interface\SyncedEntityInterface;

/**
 * Entités qu’une opération peut viser, retrouvées par leur type dans le
 * protocole. Une opération sur un type ou un champ absent de ce catalogue
 * est rejetée, jamais appliquée par réflexion (commun.md §2). Une liste
 * fixe, sans dépendance : ses méthodes sont statiques, rien à injecter.
 */
readonly class SyncedEntityCatalog
{
    /** @var list<class-string<SyncedEntityInterface>> */
    public const array ENTITY_CLASSES = [
        ShoppingList::class,
        Category::class,
        Item::class,
    ];

    /**
     * @return ?class-string<SyncedEntityInterface>
     */
    public static function findEntityClass(string $entityType): ?string
    {
        foreach (self::ENTITY_CLASSES as $entityClass) {
            if ($entityType === $entityClass::getEntityType()) {
                return $entityClass;
            }
        }

        return null;
    }

    public static function isSyncedField(string $entityType, string $field): bool
    {
        $entityClass = self::findEntityClass($entityType);
        if (null === $entityClass) {
            return false;
        }

        return \in_array($field, $entityClass::getSyncedFields(), true);
    }
}
