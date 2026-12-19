<?php

declare(strict_types=1);

namespace App\Domain\Sync\Enum;

/**
 * Décision du FieldResolver pour une modification reçue d’un champ.
 */
enum FieldResolution: string
{
    /** La modification reçue est la plus récente : elle remplace la valeur. */
    case APPLY = 'apply';

    /** La valeur détenue est plus récente : la modification reçue est ignorée. */
    case KEEP_CURRENT = 'keep_current';
}
