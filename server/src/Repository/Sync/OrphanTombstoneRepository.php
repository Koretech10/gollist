<?php

declare(strict_types=1);

namespace App\Repository\Sync;

use App\Domain\Sync\Entity\OrphanTombstone;
use Doctrine\Bundle\DoctrineBundle\Repository\ServiceEntityRepository;
use Doctrine\Persistence\ManagerRegistry;

/**
 * @extends ServiceEntityRepository<OrphanTombstone>
 */
class OrphanTombstoneRepository extends ServiceEntityRepository
{
    public function __construct(ManagerRegistry $registry)
    {
        parent::__construct($registry, OrphanTombstone::class);
    }
}
