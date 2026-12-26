<?php

declare(strict_types=1);

namespace App\Domain\Sync\Service;

use App\Domain\Sync\Entity\Notification;
use App\Domain\Sync\Entity\Operation;
use App\Domain\Sync\Entity\OrphanTombstone;
use App\Domain\Sync\Enum\EntityResolution;
use App\Domain\Sync\Enum\EntityStatus;
use App\Domain\Sync\Enum\FieldResolution;
use App\Domain\Sync\Enum\OperationKind;
use App\Domain\Sync\Enum\OverwriteDetection;
use App\Domain\Sync\Exception\UnknownSyncEntityTypeException;
use App\Domain\Sync\Exception\UnknownSyncFieldException;
use App\Domain\Sync\Interface\SyncedEntityInterface;
use App\Domain\Sync\Interface\SyncedEntityWriterInterface;
use App\Domain\Sync\Util\EntityResolver;
use App\Domain\Sync\Util\FieldResolver;
use App\Domain\Sync\Util\OverwriteDetector;
use App\Domain\Sync\ValueObject\EntityDeletion;
use App\Domain\Sync\ValueObject\FieldWrite;
use App\Domain\Sync\ValueObject\Hlc;
use App\Repository\Sync\OperationRepository;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Component\Clock\ClockInterface;
use Symfony\Component\DependencyInjection\Attribute\AutowireIterator;
use Symfony\Component\Uid\Ulid;

/**
 * Applique une opération du journal à son entité. Les règles sont celles
 * des résolveurs, les mêmes que sur le client : ce service lit l’état en
 * base, écrit leur décision et crée les notifications d’écrasement (F08).
 *
 * Une opération refusée reste au journal, sans effet : les autres appareils
 * la reçoivent et la refusent à leur tour.
 */
readonly class OperationApplier
{
    /**
     * @param iterable<SyncedEntityWriterInterface> $entityWriters
     */
    public function __construct(
        private EntityManagerInterface $entityManager,
        private OperationRepository $operationRepository,
        private EntityResolver $entityResolver,
        private FieldResolver $fieldResolver,
        private OverwriteDetector $overwriteDetector,
        private ClockInterface $clock,
        #[AutowireIterator(SyncedEntityWriterInterface::class)]
        private iterable $entityWriters,
    ) {
    }

    /**
     * @param Operation $operation opération déjà enregistrée en base
     *
     * @throws UnknownSyncEntityTypeException
     * @throws UnknownSyncFieldException
     */
    public function apply(Operation $operation): void
    {
        $entityWriter = $this->getEntityWriter($operation->getEntityType());
        $entity = $this->entityManager->find($entityWriter::getEntityClass(), $operation->getEntityId());
        $orphanTombstone = $this->entityManager->find(OrphanTombstone::class, $operation->getEntityId());
        $deletedHlc = $entity?->getDeletedHlc() ?? $orphanTombstone?->getDeletedHlc();

        $entityStatus = match (true) {
            null !== $deletedHlc => EntityStatus::DELETED,
            null !== $entity => EntityStatus::ALIVE,
            default => EntityStatus::ABSENT,
        };
        if (EntityResolution::KEEP_CURRENT === $this->entityResolver->resolve($operation->getKind(), $entityStatus)) {
            if (OperationKind::UPDATE === $operation->getKind() && null !== $deletedHlc) {
                $this->notifyRefusedUpdate($operation, $deletedHlc);
            }

            return;
        }

        match ($operation->getKind()) {
            OperationKind::CREATE => $this->applyCreation($operation, $entityWriter),
            OperationKind::UPDATE => $this->applyUpdate($operation, $entity, $entityWriter),
            OperationKind::DELETE => $this->applyDeletion($operation, $entity, $entityWriter::getEntityClass()),
        };
    }

    private function applyCreation(Operation $operation, SyncedEntityWriterInterface $entityWriter): void
    {
        $createdEntity = $entityWriter->create($operation);
        if (null !== $createdEntity) {
            $this->entityManager->persist($createdEntity);
        }
    }

    /**
     * @throws UnknownSyncFieldException
     */
    private function applyUpdate(Operation $operation, ?SyncedEntityInterface $entity, SyncedEntityWriterInterface $entityWriter): void
    {
        $field = $operation->getField();
        $previousHlc = $operation->getPreviousHlc();
        // Garanti par l’EntityResolver et les contraintes d’OperationInput.
        \assert(null !== $entity && null !== $field && null !== $previousHlc);

        $currentHlc = $entity->getFieldHlc($field);
        $currentOperation = $this->operationRepository->findOneByHlc($currentHlc);
        // Lue avant l’écriture, qui la remplace. Une valeur dont l’opération
        // a été purgée n’a plus d’auteur connu, donc personne à notifier.
        $overwriteDetection = OverwriteDetection::NO_OVERWRITE;
        if (null !== $currentOperation) {
            $overwriteDetection = $this->overwriteDetector->detect(
                currentWrite: new FieldWrite($entity->getFieldValue($field), $currentHlc, $currentOperation->getAuthor()->getId()),
                incomingWrite: $this->createIncomingWrite($operation),
                incomingPreviousHlc: $previousHlc,
            );
        }

        $fieldResolution = $this->fieldResolver->resolve(currentHlc: $currentHlc, incomingHlc: $operation->getHlc());
        if (FieldResolution::APPLY === $fieldResolution && !$entityWriter->writeField($entity, $operation)) {
            return;
        }

        if (null === $currentOperation) {
            return;
        }
        match ($overwriteDetection) {
            OverwriteDetection::NO_OVERWRITE => null,
            OverwriteDetection::INCOMING_OVERWRITES_CURRENT => $this->notify(overwrittenOperation: $currentOperation, winningOperation: $operation),
            OverwriteDetection::CURRENT_OVERWRITES_INCOMING => $this->notify(overwrittenOperation: $operation, winningOperation: $currentOperation),
        };
    }

    /**
     * @param class-string<SyncedEntityInterface> $entityClass
     *
     * @throws UnknownSyncFieldException
     */
    private function applyDeletion(Operation $operation, ?SyncedEntityInterface $entity, string $entityClass): void
    {
        if (null === $entity) {
            $this->entityManager->persist(new OrphanTombstone(
                entityId: $operation->getEntityId(),
                entityClass: $entityClass,
                deletedAt: $this->clock->now(),
                deletedHlc: $operation->getHlc(),
            ));

            return;
        }

        $currentWrites = [];
        $currentOperations = [];
        foreach ($entity::getSyncedFields() as $syncedField) {
            $currentHlc = $entity->getFieldHlc($syncedField);
            $currentOperation = $this->operationRepository->findOneByHlc($currentHlc);
            if (null === $currentOperation) {
                continue;
            }
            $currentWrites[] = new FieldWrite($entity->getFieldValue($syncedField), $currentHlc, $currentOperation->getAuthor()->getId());
            $currentOperations[(string) $currentHlc] = $currentOperation;
        }

        $previousHlc = $operation->getPreviousHlc();
        \assert(null !== $previousHlc);
        $overwrittenWrites = $this->overwriteDetector->detectWritesOverwrittenByDeletion(
            currentWrites: $currentWrites,
            incomingDeletion: new EntityDeletion($operation->getHlc(), $operation->getAuthor()->getId()),
            incomingPreviousHlc: $previousHlc,
        );
        // Une création écrit plusieurs champs : une seule notification par
        // opération écrasée.
        $overwrittenOperations = [];
        foreach ($overwrittenWrites as $overwrittenWrite) {
            $overwrittenHlc = (string) $overwrittenWrite->getHlc();
            $overwrittenOperations[$overwrittenHlc] = $currentOperations[$overwrittenHlc];
        }
        foreach ($overwrittenOperations as $overwrittenOperation) {
            $this->notify(overwrittenOperation: $overwrittenOperation, winningOperation: $operation);
        }

        $entity->delete($this->clock->now(), $operation->getHlc());
    }

    private function notifyRefusedUpdate(Operation $operation, Hlc $deletedHlc): void
    {
        $deletionOperation = $this->operationRepository->findOneByHlc($deletedHlc);
        if (null === $deletionOperation) {
            return;
        }

        $currentDeletion = new EntityDeletion($deletedHlc, $deletionOperation->getAuthor()->getId());
        if ($this->overwriteDetector->isWriteOverwrittenByDeletion($this->createIncomingWrite($operation), $currentDeletion)) {
            $this->notify(overwrittenOperation: $operation, winningOperation: $deletionOperation);
        }
    }

    private function createIncomingWrite(Operation $operation): FieldWrite
    {
        $value = $operation->getValue();
        \assert(\is_string($value) || \is_bool($value));

        return new FieldWrite($value, $operation->getHlc(), $operation->getAuthor()->getId());
    }

    private function notify(Operation $overwrittenOperation, Operation $winningOperation): void
    {
        $this->entityManager->persist(new Notification(
            id: Ulid::generate(),
            overwrittenOperation: $overwrittenOperation,
            winningOperation: $winningOperation,
        ));
    }

    /**
     * @throws UnknownSyncEntityTypeException
     */
    private function getEntityWriter(string $entityType): SyncedEntityWriterInterface
    {
        foreach ($this->entityWriters as $entityWriter) {
            if ($entityType === $entityWriter::getEntityClass()::getEntityType()) {
                return $entityWriter;
            }
        }

        throw UnknownSyncEntityTypeException::forEntityType($entityType);
    }
}
