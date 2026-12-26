<?php

declare(strict_types=1);

namespace App\Repository\Sync;

use App\Domain\Sync\Entity\Notification;
use Doctrine\Bundle\DoctrineBundle\Repository\ServiceEntityRepository;
use Doctrine\ORM\QueryBuilder;
use Doctrine\Persistence\ManagerRegistry;

/**
 * @extends ServiceEntityRepository<Notification>
 */
class NotificationRepository extends ServiceEntityRepository
{
    public function __construct(ManagerRegistry $registry)
    {
        parent::__construct($registry, Notification::class);
    }

    /**
     * @return list<Notification> de la plus ancienne à la plus récente
     */
    public function findUnreadByRecipient(string $recipientId): array
    {
        /** @var list<Notification> */
        return $this->createQueryBuilderWithOperations()
            ->andWhere('notification.recipient = :recipientId')
            ->setParameter('recipientId', $recipientId)
            ->andWhere('notification.isRead = false')
            ->getQuery()
            ->getResult()
        ;
    }

    /**
     * Notifications créées par l’application d’opérations tout juste
     * enregistrées : l’une d’elles est la gagnante ou la perdante.
     *
     * @param list<string> $operationIds
     *
     * @return list<Notification> de la plus ancienne à la plus récente
     */
    public function findByOperationIds(array $operationIds): array
    {
        /** @var list<Notification> */
        return $this->createQueryBuilderWithOperations()
            ->andWhere('overwritten_operation.id IN (:operationIds) OR winning_operation.id IN (:operationIds)')
            ->setParameter('operationIds', $operationIds)
            ->getQuery()
            ->getResult()
        ;
    }

    /**
     * Charge les deux opérations avec chaque notification, qui les cite.
     */
    private function createQueryBuilderWithOperations(): QueryBuilder
    {
        return $this->createQueryBuilder('notification')
            ->addSelect('overwritten_operation', 'winning_operation')
            ->innerJoin('notification.overwrittenOperation', 'overwritten_operation')
            ->innerJoin('notification.winningOperation', 'winning_operation')
            ->orderBy('notification.id', 'ASC')
        ;
    }
}
