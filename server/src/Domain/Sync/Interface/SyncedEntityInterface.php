<?php

declare(strict_types=1);

namespace App\Domain\Sync\Interface;

use App\Domain\Sync\ValueObject\Hlc;

/**
 * Entité synchronisée par opérations : identifiée par un ULID généré sur
 * l’appareil, supprimée par pierre tombale (commun.md §2).
 */
interface SyncedEntityInterface
{
    /**
     * Type de l’entité dans le protocole (champ entityType d’une
     * opération), déclaré explicitement plutôt que déduit du nom de la
     * classe (commun.md §2).
     */
    public static function getEntityType(): string;

    /**
     * Liste blanche des champs qu’une opération peut modifier (commun.md
     * §2) : chacun a sa colonne <champ>_hlc (CLAUDE.md §7).
     *
     * @return list<string>
     */
    public static function getSyncedFields(): array;

    public function getId(): string;

    public function getDeletedAt(): ?\DateTimeImmutable;

    public function getDeletedHlc(): ?Hlc;

    public function isDeleted(): bool;

    public function delete(\DateTimeImmutable $deletedAt, Hlc $deletedHlc): void;
}
