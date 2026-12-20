<?php

declare(strict_types=1);

namespace App\Domain\Sync\Enum;

/**
 * Décision de l’EntityResolver pour une opération reçue.
 */
enum EntityResolution: string
{
    /**
     * L’opération s’applique à l’entité. Pour une modification, le
     * FieldResolver décide ensuite champ par champ.
     */
    case APPLY = 'apply';

    /** L’état détenu de l’entité est conservé : l’opération est refusée. */
    case KEEP_CURRENT = 'keep_current';
}
