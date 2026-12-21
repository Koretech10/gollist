<?php

declare(strict_types=1);

namespace App\Domain\User\CommandHandler;

use App\Domain\User\Command\RevokeAccessTokenCommand;
use App\Domain\User\Util\AccessTokenHasher;
use App\Repository\User\AccessTokenRepository;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;

#[AsMessageHandler]
readonly class RevokeAccessTokenCommandHandler
{
    public function __construct(
        private EntityManagerInterface $entityManager,
        private AccessTokenRepository $accessTokenRepository,
        private AccessTokenHasher $accessTokenHasher,
    ) {
    }

    public function __invoke(RevokeAccessTokenCommand $command): void
    {
        $accessToken = $this->accessTokenRepository->findOneByTokenHash(
            $this->accessTokenHasher->hash($command->plainToken),
        );

        // Un jeton déjà révoqué par une requête concurrente n’est plus en base.
        if (null === $accessToken) {
            return;
        }

        $this->entityManager->remove($accessToken);
    }
}
