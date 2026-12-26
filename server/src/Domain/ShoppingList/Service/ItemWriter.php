<?php

declare(strict_types=1);

namespace App\Domain\ShoppingList\Service;

use App\Domain\ShoppingList\Entity\Category;
use App\Domain\ShoppingList\Entity\Item;
use App\Domain\ShoppingList\Entity\ShoppingList;
use App\Domain\Sync\Entity\Operation;
use App\Domain\Sync\Exception\UnknownSyncFieldException;
use App\Domain\Sync\Interface\SyncedEntityInterface;
use App\Domain\Sync\Interface\SyncedEntityWriterInterface;
use Doctrine\ORM\EntityManagerInterface;

readonly class ItemWriter implements SyncedEntityWriterInterface
{
    public function __construct(
        private EntityManagerInterface $entityManager,
    ) {
    }

    public static function getEntityClass(): string
    {
        return Item::class;
    }

    public function create(Operation $operation): ?Item
    {
        // Contenu vérifié par Item::getValueConstraints().
        /** @var array{shoppingList: string, category: string, label: string, isChecked: bool, position: string} $createdValue */
        $createdValue = $operation->getValue();

        $shoppingList = $this->entityManager->find(ShoppingList::class, $createdValue['shoppingList']);
        if (null === $shoppingList) {
            return null;
        }
        $category = $this->findCategory($shoppingList, $createdValue['category']);
        if (null === $category) {
            return null;
        }

        $item = new Item(
            id: $operation->getEntityId(),
            shoppingList: $shoppingList,
            category: $category,
            label: $createdValue['label'],
            position: $createdValue['position'],
            createdBy: $operation->getAuthor(),
            createdHlc: $operation->getHlc(),
        );
        // F13 : annuler la suppression d’un article coché le recrée coché.
        if ($createdValue['isChecked']) {
            $this->writeIsChecked($item, $operation, true);
        }

        return $item;
    }

    public function writeField(SyncedEntityInterface $entity, Operation $operation): bool
    {
        \assert($entity instanceof Item);
        $field = (string) $operation->getField();
        /** @var string|bool $value */
        $value = $operation->getValue();
        $isLatestWrite = $this->isLatestWrite($entity, $operation);

        if ('category' === $field) {
            $category = $this->findCategory($entity->getShoppingList(), (string) $value);
            if (null === $category) {
                return false;
            }
            $entity->setCategory($category, $operation->getHlc());
        } else {
            match ($field) {
                'label' => $entity->setLabel((string) $value, $operation->getHlc()),
                'isChecked' => $this->writeIsChecked($entity, $operation, (bool) $value),
                'position' => $entity->setPosition((string) $value, $operation->getHlc()),
                default => throw UnknownSyncFieldException::forEntityTypeAndField(Item::getEntityType(), $field),
            };
        }

        if ($isLatestWrite) {
            $entity->setUpdatedBy($operation->getAuthor());
        }

        return true;
    }

    /**
     * Une catégorie supprimée est acceptée : l’article y reste rattaché et
     * le client l’affiche dans « Sans catégorie » (CLAUDE.md §7).
     */
    private function findCategory(ShoppingList $shoppingList, string $categoryId): ?Category
    {
        $category = $this->entityManager->find(Category::class, $categoryId);
        if (null === $category || $category->getShoppingList() !== $shoppingList) {
            return null;
        }

        return $category;
    }

    private function writeIsChecked(Item $item, Operation $operation, bool $isChecked): void
    {
        if (!$isChecked) {
            $item->uncheck($operation->getHlc());

            return;
        }

        // Heure du geste, donnée par le HLC : hors ligne, l’opération
        // arrive bien après.
        $checkedAt = \DateTimeImmutable::createFromTimestamp(\intdiv($operation->getHlc()->getMilliseconds(), 1000));
        $item->check($operation->getHlc(), $operation->getAuthor(), $checkedAt);
    }

    /**
     * Une modification restée hors ligne peut arriver après une plus
     * récente d’un autre champ : elle ne change pas l’auteur de la dernière
     * modification de l’article.
     */
    private function isLatestWrite(Item $item, Operation $operation): bool
    {
        foreach (Item::getSyncedFields() as $syncedField) {
            if ($item->getFieldHlc($syncedField)->compareTo($operation->getHlc()) > 0) {
                return false;
            }
        }

        return true;
    }
}
