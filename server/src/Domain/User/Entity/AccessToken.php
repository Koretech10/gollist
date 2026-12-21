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
 * sa ligne (CLAUDE.md §7). Il expire après 30 jours sans usage.
 */
#[Entity(repositoryClass: AccessTokenRepository::class)]
class AccessToken
{
    public const int EXPIRATION_DAYS_WITHOUT_USE = 30;

    /**
     * Le dernier usage n’est réécrit qu’une fois par jour au plus : une
     * écriture en base à chaque requête serait inutile à l’échelle de 30 jours.
     */
    public const int USE_RECORD_INTERVAL_HOURS = 24;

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

    #[Column]
    private \DateTimeImmutable $lastUsedAt;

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
        $this->lastUsedAt = $createdAt;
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

    public function getLastUsedAt(): \DateTimeImmutable
    {
        return $this->lastUsedAt;
    }

    public function isExpiredAt(\DateTimeImmutable $now): bool
    {
        $expiresAt = $this->lastUsedAt->modify(\sprintf('+%d days', self::EXPIRATION_DAYS_WITHOUT_USE));

        return $expiresAt <= $now;
    }

    public function needsUseRecordAt(\DateTimeImmutable $now): bool
    {
        $nextRecordAt = $this->lastUsedAt->modify(\sprintf('+%d hours', self::USE_RECORD_INTERVAL_HOURS));

        return $nextRecordAt <= $now;
    }

    public function recordUseAt(\DateTimeImmutable $usedAt): void
    {
        $this->lastUsedAt = $usedAt;
    }
}
