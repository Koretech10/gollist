<?php

declare(strict_types=1);

namespace App\Repository\Sync;

use App\Domain\Sync\Entity\Operation;
use App\Domain\Sync\ValueObject\Hlc;
use Doctrine\Bundle\DoctrineBundle\Repository\ServiceEntityRepository;
use Doctrine\Persistence\ManagerRegistry;

/**
 * @extends ServiceEntityRepository<Operation>
 */
class OperationRepository extends ServiceEntityRepository
{
    public function __construct(ManagerRegistry $registry)
    {
        parent::__construct($registry, Operation::class);
    }

    /**
     * Numéro de séquence de la dernière opération enregistrée, 0 si le
     * journal est vide.
     */
    public function findLastServerSequence(): int
    {
        $lastServerSequence = $this->createQueryBuilder('operation')
            ->select('MAX(operation.serverSequence)')
            ->getQuery()
            ->getSingleScalarResult()
        ;

        if (null === $lastServerSequence) {
            return 0;
        }
        \assert(\is_int($lastServerSequence) || \is_string($lastServerSequence));

        return (int) $lastServerSequence;
    }

    /**
     * @param list<string> $operationIds
     *
     * @return list<Operation>
     */
    public function findByIds(array $operationIds): array
    {
        /** @var list<Operation> */
        return $this->createQueryBuilder('operation')
            ->andWhere('operation.id IN (:operationIds)')
            ->setParameter('operationIds', $operationIds)
            ->getQuery()
            ->getResult()
        ;
    }

    /**
     * L’opération qui a écrit une valeur ou supprimé une entité, retrouvée
     * par son HLC, unique (CLAUDE.md §7). Null si le journal a été purgé
     * depuis.
     */
    public function findOneByHlc(Hlc $hlc): ?Operation
    {
        return $this->findOneBy(['hlc' => $hlc]);
    }
}
