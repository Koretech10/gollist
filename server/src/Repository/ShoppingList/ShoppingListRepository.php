<?php

declare(strict_types=1);

namespace App\Repository\ShoppingList;

use App\Domain\ShoppingList\Entity\ShoppingList;
use App\Repository\Sync\SyncedEntityRepository;
use Doctrine\Persistence\ManagerRegistry;

/**
 * @extends SyncedEntityRepository<ShoppingList>
 */
class ShoppingListRepository extends SyncedEntityRepository
{
    public function __construct(ManagerRegistry $registry)
    {
        parent::__construct($registry, ShoppingList::class);
    }
}
