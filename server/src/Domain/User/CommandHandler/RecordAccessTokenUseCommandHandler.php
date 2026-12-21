<?php

declare(strict_types=1);

namespace App\Domain\User\CommandHandler;

use App\Domain\User\Command\RecordAccessTokenUseCommand;
use App\Repository\User\AccessTokenRepository;
use Symfony\Component\Clock\ClockInterface;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;

#[AsMessageHandler]
readonly class RecordAccessTokenUseCommandHandler
{
    public function __construct(
        private AccessTokenRepository $accessTokenRepository,
        private ClockInterface $clock,
    ) {
    }

    public function __invoke(RecordAccessTokenUseCommand $command): void
    {
        // Un jeton révoqué entre-temps par une requête concurrente n’a plus
        // d’usage à noter.
        $this->accessTokenRepository->find($command->accessTokenId)?->recordUseAt($this->clock->now());
    }
}
