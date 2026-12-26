<?php

declare(strict_types=1);

namespace App\Domain\Sync\CommandHandler;

use App\Domain\Sync\ApiResource\RecordedOperation;
use App\Domain\Sync\Command\PublishOperationBatchCommand;
use App\Domain\Sync\Util\MercureTopics;
use App\Repository\Sync\OperationRepository;
use Psr\Log\LoggerInterface;
use Symfony\Component\Mercure\HubInterface;
use Symfony\Component\Mercure\Update;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;

#[AsMessageHandler]
readonly class PublishOperationBatchCommandHandler
{
    private const string OPERATIONS_EVENT = 'operations';

    public function __construct(
        private HubInterface $hub,
        private LoggerInterface $logger,
        private OperationRepository $operationRepository,
    ) {
    }

    public function __invoke(PublishOperationBatchCommand $command): void
    {
        $recordedOperations = [];
        foreach ($this->operationRepository->findByIds($command->operationIds) as $operation) {
            $recordedOperations[] = RecordedOperation::fromOperation($operation);
        }

        $this->publish(MercureTopics::OPERATIONS, self::OPERATIONS_EVENT, ['operations' => $recordedOperations]);
    }

    /**
     * @param array<string, list<object>> $content objets publiés tels que l’API les renvoie
     */
    private function publish(string $topic, string $eventType, array $content): void
    {
        try {
            $this->hub->publish(new Update(
                topics: $topic,
                data: \json_encode($content, \JSON_THROW_ON_ERROR | \JSON_UNESCAPED_UNICODE | \JSON_UNESCAPED_SLASHES),
                private: true,
                type: $eventType,
            ));
        } catch (\RuntimeException $hubException) {
            // Les opérations sont enregistrées : l’envoi a réussi, et les
            // autres appareils les recevront au rattrapage.
            $this->logger->error('La publication sur le hub Mercure a échoué.', ['topic' => $topic, 'exception' => $hubException]);
        }
    }
}
