<?php

declare(strict_types=1);

namespace App\Domain\ShoppingList\Service;

use App\Domain\ShoppingList\Entity\Category;
use App\Domain\ShoppingList\Entity\ShoppingList;
use App\Domain\Sync\Entity\Operation;
use App\Domain\Sync\Exception\UnknownSyncFieldException;
use App\Domain\Sync\Interface\SyncedEntityInterface;
use App\Domain\Sync\Interface\SyncedEntityWriterInterface;
use Doctrine\ORM\EntityManagerInterface;

readonly class CategoryWriter implements SyncedEntityWriterInterface
{
    public function __construct(
        private EntityManagerInterface $entityManager,
    ) {
    }

    public static function getEntityClass(): string
    {
        return Category::class;
    }

    public function create(Operation $operation): ?Category
    {
        // Contenu vérifié par Category::getValueConstraints().
        /** @var array{shoppingList: string, name: string, position: string, isDefault: bool} $createdValue */
        $createdValue = $operation->getValue();

        $shoppingList = $this->entityManager->find(ShoppingList::class, $createdValue['shoppingList']);
        if (null === $shoppingList) {
            return null;
        }

        return new Category(
            id: $operation->getEntityId(),
            shoppingList: $shoppingList,
            name: $createdValue['name'],
            position: $createdValue['position'],
            isDefault: $createdValue['isDefault'],
            createdHlc: $operation->getHlc(),
        );
    }

    public function writeField(SyncedEntityInterface $entity, Operation $operation): bool
    {
        \assert($entity instanceof Category);
        $field = (string) $operation->getField();
        /** @var string $value */
        $value = $operation->getValue();

        match ($field) {
            'name' => $entity->setName($value, $operation->getHlc()),
            'position' => $entity->setPosition($value, $operation->getHlc()),
            default => throw UnknownSyncFieldException::forEntityTypeAndField(Category::getEntityType(), $field),
        };

        return true;
    }
}
