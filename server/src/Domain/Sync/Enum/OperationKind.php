<?php

declare(strict_types=1);

namespace App\Domain\Sync\Enum;

/**
 * Genre d’une opération, transporté par son champ kind et jamais déduit de
 * field ou de value (CLAUDE.md §7). Le client déclare les mêmes valeurs.
 */
enum OperationKind: string
{
    case CREATE = 'create';
    case UPDATE = 'update';
    case DELETE = 'delete';
}
