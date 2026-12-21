<?php

declare(strict_types=1);

namespace App\Repository\User;

use App\Domain\User\Entity\User;
use App\Domain\User\Exception\UserNotFoundException;
use Doctrine\Bundle\DoctrineBundle\Repository\ServiceEntityRepository;
use Doctrine\Persistence\ManagerRegistry;

/**
 * @extends ServiceEntityRepository<User>
 */
class UserRepository extends ServiceEntityRepository
{
    public function __construct(ManagerRegistry $registry)
    {
        parent::__construct($registry, User::class);
    }

    /**
     * @throws UserNotFoundException
     */
    public function getById(string $userId): User
    {
        return $this->find($userId) ?? throw UserNotFoundException::forId($userId);
    }
}
