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
     * Nombre d’opérations conservées après un numéro de séquence, jusqu’à un
     * autre compris.
     */
    public function countInSequenceRange(int $lastKnownSequence, int $lastServerSequence): int
    {
        $operationCount = $this->createQueryBuilder('operation')
            ->select('COUNT(operation.id)')
            ->andWhere('operation.serverSequence > :lastKnownSequence')
            ->andWhere('operation.serverSequence <= :lastServerSequence')
            ->setParameter('lastKnownSequence', $lastKnownSequence)
            ->setParameter('lastServerSequence', $lastServerSequence)
            ->getQuery()
            ->getSingleScalarResult()
        ;
        \assert(\is_int($operationCount) || \is_string($operationCount));

        return (int) $operationCount;
    }

    /**
     * @return list<Operation> par numéro de séquence croissant
     */
    public function findSinceSequence(int $lastKnownSequence, int $maxOperationCount): array
    {
        /** @var list<Operation> */
        return $this->createQueryBuilder('operation')
            ->andWhere('operation.serverSequence > :lastKnownSequence')
            ->setParameter('lastKnownSequence', $lastKnownSequence)
            ->orderBy('operation.serverSequence', 'ASC')
            ->setMaxResults($maxOperationCount)
            ->getQuery()
            ->getResult()
        ;
    }

    /**
     * @param list<string> $operationIds
     *
     * @return list<Operation> par numéro de séquence croissant
     */
    public function findByIds(array $operationIds): array
    {
        /** @var list<Operation> */
        return $this->createQueryBuilder('operation')
            ->andWhere('operation.id IN (:operationIds)')
            ->setParameter('operationIds', $operationIds)
            ->orderBy('operation.serverSequence', 'ASC')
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

    /**
     * Id de l’opération qui porte chaque HLC déjà enregistré.
     *
     * @param list<string> $hlcs
     *
     * @return array<string, string>
     */
    public function findIdsByHlcs(array $hlcs): array
    {
        /** @var list<array{id: string, hlc: Hlc}> $rows */
        $rows = $this->createQueryBuilder('operation')
            ->select('operation.id', 'operation.hlc')
            ->andWhere('operation.hlc IN (:hlcs)')
            ->setParameter('hlcs', $hlcs)
            ->getQuery()
            ->getArrayResult()
        ;

        $operationIdsByHlc = [];
        foreach ($rows as $row) {
            $operationIdsByHlc[(string) $row['hlc']] = $row['id'];
        }

        return $operationIdsByHlc;
    }
}
