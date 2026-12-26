<?php

declare(strict_types=1);

namespace App\Domain\Sync\Entity;

use App\Doctrine\Type\HlcType;
use App\Domain\Sync\Interface\SyncedEntityInterface;
use App\Domain\Sync\ValueObject\Hlc;
use App\Repository\Sync\OrphanTombstoneRepository;
use Doctrine\ORM\Mapping\Column;
use Doctrine\ORM\Mapping\Entity;
use Doctrine\ORM\Mapping\GeneratedValue;
use Doctrine\ORM\Mapping\Id;

/**
 * Pierre tombale d’une entité supprimée sans être connue du serveur :
 * suppression reçue avant la création, ou après la purge. Une création
 * reçue ensuite est refusée, pour que l’entité ne réapparaisse pas. Elle
 * vit hors de la table de son entité, dont les colonnes restent
 * obligatoires, et se purge comme les autres pierres tombales
 * (CLAUDE.md §7).
 */
#[Entity(repositoryClass: OrphanTombstoneRepository::class)]
class OrphanTombstone
{
    /** L’ULID généré par l’appareil identifie l’entité, quel que soit son type. */
    #[Id]
    #[Column(length: 26)]
    #[GeneratedValue(strategy: 'NONE')]
    private string $entityId;

    /** Type de l’entité dans le protocole (SyncedEntityInterface::getEntityType()). */
    #[Column(length: 20)]
    private string $entityType;

    /** Heure du serveur à la suppression : elle date la purge. */
    #[Column]
    private \DateTimeImmutable $deletedAt;

    #[Column(type: HlcType::NAME)]
    private Hlc $deletedHlc;

    /**
     * @param class-string<SyncedEntityInterface> $entityClass classe de l’entité supprimée
     */
    public function __construct(
        string $entityId,
        string $entityClass,
        \DateTimeImmutable $deletedAt,
        Hlc $deletedHlc,
    ) {
        $this->entityId = $entityId;
        $this->entityType = $entityClass::getEntityType();
        $this->deletedAt = $deletedAt;
        $this->deletedHlc = $deletedHlc;
    }

    public function getEntityId(): string
    {
        return $this->entityId;
    }

    public function getEntityType(): string
    {
        return $this->entityType;
    }

    public function getDeletedAt(): \DateTimeImmutable
    {
        return $this->deletedAt;
    }

    public function getDeletedHlc(): Hlc
    {
        return $this->deletedHlc;
    }
}
