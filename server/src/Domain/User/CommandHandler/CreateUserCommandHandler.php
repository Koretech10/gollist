<?php

declare(strict_types=1);

namespace App\Domain\User\CommandHandler;

use App\Domain\User\Command\CreateUserCommand;
use App\Domain\User\Entity\User;
use App\Domain\User\Exception\UsernameAlreadyUsedException;
use App\Repository\User\UserRepository;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;
use Symfony\Component\PasswordHasher\Hasher\PasswordHasherFactoryInterface;
use Symfony\Component\Uid\Factory\UlidFactory;

#[AsMessageHandler]
readonly class CreateUserCommandHandler
{
    public function __construct(
        private UserRepository $userRepository,
        private EntityManagerInterface $entityManager,
        private PasswordHasherFactoryInterface $passwordHasherFactory,
        private UlidFactory $ulidFactory,
    ) {
    }

    /**
     * @throws UsernameAlreadyUsedException
     */
    public function __invoke(CreateUserCommand $command): void
    {
        if (null !== $this->userRepository->findOneByUsername($command->username)) {
            throw UsernameAlreadyUsedException::forUsername($command->username);
        }

        $passwordHash = $this->passwordHasherFactory
            ->getPasswordHasher(User::class)
            ->hash($command->plainPassword)
        ;

        $this->entityManager->persist(new User(
            id: $this->ulidFactory->create()->toBase32(),
            username: $command->username,
            name: $command->name,
            passwordHash: $passwordHash,
            role: $command->role,
        ));
    }
}
