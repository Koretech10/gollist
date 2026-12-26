<?php

declare(strict_types=1);

namespace App\Repository\ShoppingList;

use App\Domain\ShoppingList\Entity\Category;
use Doctrine\Bundle\DoctrineBundle\Repository\ServiceEntityRepository;
use Doctrine\Persistence\ManagerRegistry;

/**
 * @extends ServiceEntityRepository<Category>
 */
class CategoryRepository extends ServiceEntityRepository
{
    public function __construct(ManagerRegistry $registry)
    {
        parent::__construct($registry, Category::class);
    }

    /**
     * Liste de chaque catégorie connue, par identifiant. Sans charger les
     * entités : lues avant le verrou qui sérialise les lots, elles
     * serviraient ensuite périmées à la résolution.
     *
     * @param list<string> $categoryIds
     *
     * @return array<string, string>
     */
    public function findShoppingListIds(array $categoryIds): array
    {
        /** @var list<array{id: string, shoppingListId: string}> $rows */
        $rows = $this->createQueryBuilder('category')
            ->select('category.id', 'IDENTITY(category.shoppingList) AS shoppingListId')
            ->andWhere('category.id IN (:categoryIds)')
            ->setParameter('categoryIds', $categoryIds)
            ->getQuery()
            ->getArrayResult()
        ;

        return \array_column($rows, 'shoppingListId', 'id');
    }
}
