<?php

declare(strict_types=1);

namespace App\Domain\ShoppingList\Service;

use App\Domain\ShoppingList\Entity\ShoppingList;
use App\Domain\Sync\Entity\Operation;
use App\Domain\Sync\Exception\UnknownSyncFieldException;
use App\Domain\Sync\Interface\SyncedEntityInterface;
use App\Domain\Sync\Interface\SyncedEntityWriterInterface;

readonly class ShoppingListWriter implements SyncedEntityWriterInterface
{
    public static function getEntityClass(): string
    {
        return ShoppingList::class;
    }

    public function create(Operation $operation): ShoppingList
    {
        // Contenu vérifié par ShoppingList::getValueConstraints().
        /** @var array{name: string, isArchived: bool, position: string} $createdValue */
        $createdValue = $operation->getValue();

        $shoppingList = new ShoppingList(
            id: $operation->getEntityId(),
            name: $createdValue['name'],
            position: $createdValue['position'],
            createdHlc: $operation->getHlc(),
        );
        $shoppingList->setIsArchived($createdValue['isArchived'], $operation->getHlc());

        return $shoppingList;
    }

    public function writeField(SyncedEntityInterface $entity, Operation $operation): bool
    {
        \assert($entity instanceof ShoppingList);
        $field = (string) $operation->getField();
        /** @var string|bool $value */
        $value = $operation->getValue();

        match ($field) {
            'name' => $entity->setName((string) $value, $operation->getHlc()),
            'isArchived' => $entity->setIsArchived((bool) $value, $operation->getHlc()),
            'position' => $entity->setPosition((string) $value, $operation->getHlc()),
            default => throw UnknownSyncFieldException::forEntityTypeAndField(ShoppingList::getEntityType(), $field),
        };

        return true;
    }
}
