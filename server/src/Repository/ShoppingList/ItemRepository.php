<?php

declare(strict_types=1);

namespace App\Repository\ShoppingList;

use App\Domain\ShoppingList\Entity\Item;
use Doctrine\Bundle\DoctrineBundle\Repository\ServiceEntityRepository;
use Doctrine\Persistence\ManagerRegistry;

/**
 * @extends ServiceEntityRepository<Item>
 */
class ItemRepository extends ServiceEntityRepository
{
    public function __construct(ManagerRegistry $registry)
    {
        parent::__construct($registry, Item::class);
    }

    /**
     * Liste de chaque article connu, par identifiant. Sans charger les
     * entités : lues avant le verrou qui sérialise les lots, elles
     * serviraient ensuite périmées à la résolution.
     *
     * @param list<string> $itemIds
     *
     * @return array<string, string>
     */
    public function findShoppingListIds(array $itemIds): array
    {
        /** @var list<array{id: string, shoppingListId: string}> $rows */
        $rows = $this->createQueryBuilder('item')
            ->select('item.id', 'IDENTITY(item.shoppingList) AS shoppingListId')
            ->andWhere('item.id IN (:itemIds)')
            ->setParameter('itemIds', $itemIds)
            ->getQuery()
            ->getArrayResult()
        ;

        return \array_column($rows, 'shoppingListId', 'id');
    }
}
