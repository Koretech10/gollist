<?php

declare(strict_types=1);

namespace App\Domain\Sync\CommandHandler;

use App\Domain\Sync\Command\PublishOperationBatchCommand;
use App\Domain\Sync\Command\RecordOperationBatchCommand;
use App\Domain\Sync\Entity\Operation;
use App\Domain\Sync\Enum\OperationKind;
use App\Domain\Sync\Exception\InvalidHlcException;
use App\Domain\Sync\Exception\UnknownSyncEntityTypeException;
use App\Domain\Sync\Exception\UnknownSyncFieldException;
use App\Domain\Sync\Service\OperationApplier;
use App\Domain\Sync\Service\OperationJournalLock;
use App\Domain\Sync\ValueObject\Hlc;
use App\Domain\User\Exception\UserNotFoundException;
use App\Repository\Sync\OperationRepository;
use App\Repository\User\UserRepository;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Component\DependencyInjection\Attribute\Target;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;
use Symfony\Component\Messenger\MessageBusInterface;
use Symfony\Component\Messenger\Stamp\DispatchAfterCurrentBusStamp;

#[AsMessageHandler]
readonly class RecordOperationBatchCommandHandler
{
    public function __construct(
        #[Target('command.bus')]
        private MessageBusInterface $commandBus,
        private EntityManagerInterface $entityManager,
        private OperationApplier $operationApplier,
        private OperationJournalLock $operationJournalLock,
        private OperationRepository $operationRepository,
        private UserRepository $userRepository,
    ) {
    }

    /**
     * @throws InvalidHlcException
     * @throws UnknownSyncEntityTypeException
     * @throws UnknownSyncFieldException
     * @throws UserNotFoundException
     */
    public function __invoke(RecordOperationBatchCommand $command): void
    {
        // Un lot à la fois, jusqu’à la fin de sa transaction (middleware
        // doctrine_transaction) : les numéros de séquence deviennent
        // visibles dans l’ordre où ils sont attribués. Sans cela, un lot
        // validé après un numéro plus grand serait sauté par le rattrapage
        // de l’appareil qui a déjà vu ce numéro. Le verrou attend aussi un
        // renvoi du même lot en cours.
        $this->operationJournalLock->acquireForWriting();

        $author = $this->userRepository->getById($command->authorId);
        $operationIds = [];
        foreach ($command->operations as $operationInput) {
            $operationIds[] = $operationInput->id;
        }
        $recordedOperationIds = [];
        foreach ($this->operationRepository->findByIds($operationIds) as $knownOperation) {
            $recordedOperationIds[$knownOperation->getId()] = true;
        }

        $recordedOperations = [];
        $serverSequence = $this->operationRepository->findLastServerSequence();
        foreach ($command->operations as $operationInput) {
            // Une opération renvoyée après une coupure, ou deux fois dans
            // le même lot, est confirmée sans être enregistrée de nouveau.
            if (isset($recordedOperationIds[$operationInput->id])) {
                continue;
            }

            ++$serverSequence;
            $recordedOperation = new Operation(
                id: $operationInput->id,
                actionId: $operationInput->actionId,
                deviceId: $operationInput->deviceId,
                author: $author,
                kind: OperationKind::from($operationInput->kind),
                entityType: $operationInput->entityType,
                entityId: $operationInput->entityId,
                field: $operationInput->field,
                value: $operationInput->value,
                hlc: Hlc::fromString($operationInput->hlc),
                previousHlc: null === $operationInput->previousHlc ? null : Hlc::fromString($operationInput->previousHlc),
                serverSequence: $serverSequence,
            );
            $this->entityManager->persist($recordedOperation);
            $recordedOperations[] = $recordedOperation;
            $recordedOperationIds[$operationInput->id] = true;
        }

        // Le journal d’abord : l’auteur d’une valeur s’y lit en base, y
        // compris quand elle vient d’une opération du même lot.
        $this->entityManager->flush();
        foreach ($recordedOperations as $recordedOperation) {
            $this->operationApplier->apply($recordedOperation);
        }

        if ([] !== $recordedOperations) {
            // Après cette commande, donc après la validation de sa
            // transaction : un appareil ne reçoit jamais une opération que
            // le serveur n’a pas enregistrée.
            $this->commandBus->dispatch(
                new PublishOperationBatchCommand(\array_map(static fn (Operation $operation): string => $operation->getId(), $recordedOperations)),
                [new DispatchAfterCurrentBusStamp()],
            );
        }
    }
}
