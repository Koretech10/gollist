<?php

declare(strict_types=1);

namespace App\Validator\Sync;

use Symfony\Component\Validator\Constraints\Compound;
use Symfony\Component\Validator\Constraints\NotNull;
use Symfony\Component\Validator\Constraints\Sequentially;
use Symfony\Component\Validator\Constraints\Type;

/**
 * Booléen JSON : ni 0 et 1, ni null.
 */
#[\Attribute(\Attribute::TARGET_PROPERTY)]
class SyncedBoolean extends Compound
{
    protected function getConstraints(array $options): array
    {
        return [
            new Sequentially([
                new NotNull(message: 'La valeur est un booléen.'),
                new Type('bool', message: 'La valeur est un booléen.'),
            ]),
        ];
    }
}
