<?php

declare(strict_types=1);

namespace App\Domain\Sync\Util;

use App\Domain\Sync\Enum\EntityResolution;
use App\Domain\Sync\Enum\EntityStatus;
use App\Domain\Sync\Enum\OperationKind;

/**
 * Résout une opération reçue face à l’état de son entité, avant toute
 * résolution par champ (FieldResolver). La suppression gagne toujours,
 * même contre une modification plus récente : une entité supprimée le
 * reste, et une modification ne crée jamais d’entité. Le client applique
 * la même règle (EntityResolver en Dart).
 */
readonly class EntityResolver
{
    public function resolve(OperationKind $operationKind, EntityStatus $entityStatus): EntityResolution
    {
        $isApplicable = match ($operationKind) {
            // L’id d’une entité, généré par l’appareil, est neuf : une
            // création ne vise jamais une entité connue, même supprimée.
            OperationKind::CREATE => EntityStatus::ABSENT === $entityStatus,
            // Une suppression déjà reçue, ou concurrente d’une autre, ne
            // change rien à une entité déjà supprimée.
            OperationKind::UPDATE, OperationKind::DELETE => EntityStatus::ALIVE === $entityStatus,
        };

        if ($isApplicable) {
            return EntityResolution::APPLY;
        }

        return EntityResolution::KEEP_CURRENT;
    }
}
