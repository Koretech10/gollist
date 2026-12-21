<?php

declare(strict_types=1);

namespace App\Repository\User;

use App\Domain\User\Entity\AccessToken;
use Doctrine\Bundle\DoctrineBundle\Repository\ServiceEntityRepository;
use Doctrine\Persistence\ManagerRegistry;

/**
 * @extends ServiceEntityRepository<AccessToken>
 */
class AccessTokenRepository extends ServiceEntityRepository
{
    public function __construct(ManagerRegistry $registry)
    {
        parent::__construct($registry, AccessToken::class);
    }

    public function findOneByTokenHash(string $tokenHash): ?AccessToken
    {
        /** @var ?AccessToken */
        return $this->createQueryBuilder('access_token')
            ->andWhere('access_token.tokenHash = :tokenHash')
            ->setParameter('tokenHash', $tokenHash)
            ->getQuery()
            ->getOneOrNullResult()
        ;
    }
}
