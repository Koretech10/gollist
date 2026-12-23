<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiProcessor;

use ApiPlatform\Metadata\Operation as ApiPlatformOperation;
use ApiPlatform\State\ProcessorInterface;
use App\Domain\Sync\ApiResource\OperationBatchReceipt;
use App\Domain\Sync\Command\RecordOperationBatchCommand;
use App\Domain\Sync\DTO\OperationBatchInput;
use App\Domain\Sync\Query\GetOperationBatchReceiptQuery;
use App\Domain\User\Entity\User;
use App\Messenger\QueryBusTrait;
use Symfony\Bundle\SecurityBundle\Security;
use Symfony\Component\DependencyInjection\Attribute\Target;
use Symfony\Component\Messenger\MessageBusInterface;

/**
 * @implements ProcessorInterface<OperationBatchInput, OperationBatchReceipt>
 */
readonly class PushOperationBatchProcessor implements ProcessorInterface
{
    use QueryBusTrait;

    public function __construct(
        private Security $security,
        #[Target('command.bus')]
        private MessageBusInterface $commandBus,
        #[Target('query.bus')]
        private MessageBusInterface $queryBus,
    ) {
    }

    public function process(mixed $data, ApiPlatformOperation $operation, array $uriVariables = [], array $context = []): OperationBatchReceipt
    {
        $currentUser = $this->security->getUser();
        \assert($currentUser instanceof User);

        $this->commandBus->dispatch(new RecordOperationBatchCommand(
            authorId: $currentUser->getId(),
            operations: $data->operations,
        ));

        $operationIds = [];
        foreach ($data->operations as $operationInput) {
            $operationIds[] = $operationInput->id;
        }
        $operationBatchReceipt = $this->query(new GetOperationBatchReceiptQuery(operationIds: $operationIds));
        \assert($operationBatchReceipt instanceof OperationBatchReceipt);

        return $operationBatchReceipt;
    }
}
