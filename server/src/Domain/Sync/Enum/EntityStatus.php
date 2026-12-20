<?php

declare(strict_types=1);

namespace App\Domain\Sync\Enum;

/**
 * État d’une entité synchronisée face à une opération reçue.
 */
enum EntityStatus: string
{
    /** L’entité n’a jamais été créée, ou sa pierre tombale a été purgée. */
    case ABSENT = 'absent';

    case ALIVE = 'alive';

    /** L’entité porte une pierre tombale (deletedAt). */
    case DELETED = 'deleted';
}
