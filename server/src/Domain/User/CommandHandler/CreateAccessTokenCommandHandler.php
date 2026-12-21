<?php

declare(strict_types=1);

namespace App\Domain\User\CommandHandler;

use App\Domain\User\Command\CreateAccessTokenCommand;
use App\Domain\User\Entity\AccessToken;
use App\Domain\User\Exception\UserNotFoundException;
use App\Domain\User\Util\AccessTokenHasher;
use App\Repository\User\UserRepository;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Component\Clock\ClockInterface;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;
use Symfony\Component\Uid\Ulid;

#[AsMessageHandler]
readonly class CreateAccessTokenCommandHandler
{
    public function __construct(
        private EntityManagerInterface $entityManager,
        private UserRepository $userRepository,
        private AccessTokenHasher $accessTokenHasher,
        private ClockInterface $clock,
    ) {
    }

    /**
     * @throws UserNotFoundException
     */
    public function __invoke(CreateAccessTokenCommand $command): void
    {
        $this->entityManager->persist(new AccessToken(
            id: Ulid::generate(),
            user: $this->userRepository->getById($command->userId),
            tokenHash: $this->accessTokenHasher->hash($command->plainToken),
            createdAt: $this->clock->now(),
        ));
    }
}
