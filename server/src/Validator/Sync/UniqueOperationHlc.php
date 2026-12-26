<?php

declare(strict_types=1);

namespace App\Validator\Sync;

use Symfony\Component\Validator\Constraint;

/**
 * Un HLC n’appartient qu’à une opération : l’auteur d’une valeur s’y
 * retrouve (CLAUDE.md §7). Se pose sur la classe qui porte un lot
 * d’opérations.
 */
#[\Attribute(\Attribute::TARGET_CLASS)]
class UniqueOperationHlc extends Constraint
{
    public string $message = 'Le HLC « {{ hlc }} » est déjà celui de l’opération « {{ operation }} ».';

    public function getTargets(): string
    {
        return self::CLASS_CONSTRAINT;
    }
}
