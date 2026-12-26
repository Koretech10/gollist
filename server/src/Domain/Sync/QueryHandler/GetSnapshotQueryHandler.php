<?php

declare(strict_types=1);

namespace App\Domain\Sync\QueryHandler;

use App\Domain\ShoppingList\Entity\Category;
use App\Domain\ShoppingList\Entity\Item;
use App\Domain\ShoppingList\Entity\ShoppingList;
use App\Domain\Sync\ApiResource\Snapshot;
use App\Domain\Sync\ApiResource\SnapshotCategory;
use App\Domain\Sync\ApiResource\SnapshotItem;
use App\Domain\Sync\ApiResource\SnapshotShoppingList;
use App\Domain\Sync\ApiResource\SnapshotTombstone;
use App\Domain\Sync\Query\GetSnapshotQuery;
use App\Domain\Sync\Service\OperationJournalLock;
use App\Repository\ShoppingList\CategoryRepository;
use App\Repository\ShoppingList\ItemRepository;
use App\Repository\ShoppingList\ShoppingListRepository;
use App\Repository\Sync\OperationRepository;
use App\Repository\Sync\OrphanTombstoneRepository;
use Doctrine\DBAL\Connection;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;

#[AsMessageHandler]
readonly class GetSnapshotQueryHandler
{
    public function __construct(
        private Connection $connection,
        private OperationJournalLock $operationJournalLock,
        private OperationRepository $operationRepository,
        private ShoppingListRepository $shoppingListRepository,
        private CategoryRepository $categoryRepository,
        private ItemRepository $itemRepository,
        private OrphanTombstoneRepository $orphanTombstoneRepository,
    ) {
    }

    public function __invoke(GetSnapshotQuery $query): Snapshot
    {
        // Plusieurs lectures : aucun lot ne doit s’appliquer entre elles,
        // sinon un article pourrait désigner une catégorie absente.
        return $this->connection->transactional(function (): Snapshot {
            $this->operationJournalLock->acquireForReading();

            return $this->readSnapshot();
        });
    }

    private function readSnapshot(): Snapshot
    {
        return new Snapshot(
            lastServerSequence: $this->operationRepository->findLastServerSequence(),
            shoppingLists: \array_map(SnapshotShoppingList::fromShoppingList(...), $this->shoppingListRepository->findAlive()),
            categories: \array_map(SnapshotCategory::fromCategory(...), $this->categoryRepository->findAlive()),
            items: \array_map(SnapshotItem::fromItem(...), $this->itemRepository->findAlive()),
            tombstones: $this->readTombstones(),
        );
    }

    /**
     * @return list<SnapshotTombstone>
     */
    private function readTombstones(): array
    {
        $deletedHlcsByType = [
            ShoppingList::getEntityType() => $this->shoppingListRepository->findDeletedHlcs(),
            Category::getEntityType() => $this->categoryRepository->findDeletedHlcs(),
            Item::getEntityType() => $this->itemRepository->findDeletedHlcs(),
        ];

        $tombstones = [];
        foreach ($deletedHlcsByType as $entityType => $deletedHlcs) {
            foreach ($deletedHlcs as $entityId => $deletedHlc) {
                $tombstones[] = new SnapshotTombstone($entityType, $entityId, (string) $deletedHlc);
            }
        }
        foreach ($this->orphanTombstoneRepository->findBy([], ['entityId' => 'ASC']) as $orphanTombstone) {
            $tombstones[] = new SnapshotTombstone(
                $orphanTombstone->getEntityType(),
                $orphanTombstone->getEntityId(),
                (string) $orphanTombstone->getDeletedHlc(),
            );
        }

        return $tombstones;
    }
}
