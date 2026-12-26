<?php

declare(strict_types=1);

namespace App\Repository\Sync;

use App\Domain\Sync\Interface\SyncedEntityInterface;
use App\Domain\Sync\ValueObject\Hlc;
use Doctrine\Bundle\DoctrineBundle\Repository\ServiceEntityRepository;

/**
 * Lectures communes aux entités synchronisées, pour l’instantané.
 *
 * @template T of SyncedEntityInterface
 *
 * @extends ServiceEntityRepository<T>
 */
abstract class SyncedEntityRepository extends ServiceEntityRepository
{
    /**
     * @return list<T> les entités qui ne sont pas supprimées
     */
    public function findAlive(): array
    {
        /** @var list<T> */
        return $this->createQueryBuilder('synced_entity')
            ->andWhere('synced_entity.deletedHlc IS NULL')
            ->orderBy('synced_entity.id', 'ASC')
            ->getQuery()
            ->getResult()
        ;
    }

    /**
     * @return array<string, Hlc> HLC de la suppression de chaque entité
     *                            supprimée, par identifiant
     */
    public function findDeletedHlcs(): array
    {
        /** @var list<array{id: string, deletedHlc: Hlc}> $rows */
        $rows = $this->createQueryBuilder('synced_entity')
            ->select('synced_entity.id', 'synced_entity.deletedHlc')
            ->andWhere('synced_entity.deletedHlc IS NOT NULL')
            ->orderBy('synced_entity.id', 'ASC')
            ->getQuery()
            ->getArrayResult()
        ;

        return \array_column($rows, 'deletedHlc', 'id');
    }
}
