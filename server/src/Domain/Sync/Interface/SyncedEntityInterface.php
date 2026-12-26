<?php

declare(strict_types=1);

namespace App\Domain\Sync\Interface;

use App\Domain\Sync\Exception\UnknownSyncFieldException;
use App\Domain\Sync\ValueObject\Hlc;
use Symfony\Component\Validator\Constraint;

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

    /**
     * Contrainte de chaque valeur que porte la création de l’entité, rangée
     * par clé : les champs synchronisés, que leur modification vérifie de
     * la même façon, et ceux que la création fixe.
     *
     * @return array<string, Constraint>
     */
    public static function getValueConstraints(): array;

    public function getId(): string;

    /**
     * Valeur détenue d’un champ synchronisé, telle que la transporte une
     * opération : une référence y est l’ULID de l’entité visée.
     *
     * @throws UnknownSyncFieldException
     */
    public function getFieldValue(string $field): string|bool;

    /**
     * @throws UnknownSyncFieldException
     */
    public function getFieldHlc(string $field): Hlc;

    public function getDeletedAt(): ?\DateTimeImmutable;

    public function getDeletedHlc(): ?Hlc;

    public function isDeleted(): bool;

    public function delete(\DateTimeImmutable $deletedAt, Hlc $deletedHlc): void;
}
