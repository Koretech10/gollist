<?php

declare(strict_types=1);

namespace App\Domain\User\Entity;

use App\Repository\User\AccessTokenRepository;
use Doctrine\ORM\Mapping\Column;
use Doctrine\ORM\Mapping\Entity;
use Doctrine\ORM\Mapping\GeneratedValue;
use Doctrine\ORM\Mapping\Id;
use Doctrine\ORM\Mapping\JoinColumn;
use Doctrine\ORM\Mapping\ManyToOne;

/**
 * Jeton de session d’un appareil connecté. Seule son empreinte est stockée :
 * la valeur en clair n’est connue que du client. Le révoquer, c’est supprimer
 * sa ligne (CLAUDE.md §7).
 */
#[Entity(repositoryClass: AccessTokenRepository::class)]
class AccessToken
{
    #[Id]
    #[Column(length: 26)]
    #[GeneratedValue(strategy: 'NONE')]
    private string $id;

    #[ManyToOne]
    #[JoinColumn(nullable: false, onDelete: 'CASCADE')]
    private User $user;

    #[Column(length: 64, unique: true)]
    private string $tokenHash;

    #[Column]
    private \DateTimeImmutable $createdAt;

    public function __construct(
        string $id,
        User $user,
        string $tokenHash,
        \DateTimeImmutable $createdAt,
    ) {
        $this->id = $id;
        $this->user = $user;
        $this->tokenHash = $tokenHash;
        $this->createdAt = $createdAt;
    }

    public function getId(): string
    {
        return $this->id;
    }

    public function getUser(): User
    {
        return $this->user;
    }

    public function getTokenHash(): string
    {
        return $this->tokenHash;
    }

    public function getCreatedAt(): \DateTimeImmutable
    {
        return $this->createdAt;
    }
}
