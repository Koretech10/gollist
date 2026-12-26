<?php

declare(strict_types=1);

namespace App\Validator\Sync;

use Symfony\Component\Validator\Constraints\Compound;
use Symfony\Component\Validator\Constraints\NotBlank;
use Symfony\Component\Validator\Constraints\Sequentially;
use Symfony\Component\Validator\Constraints\Type;
use Symfony\Component\Validator\Constraints\Ulid;

/**
 * Référence à une autre entité synchronisée, par son ULID.
 */
#[\Attribute(\Attribute::TARGET_PROPERTY)]
class SyncedReference extends Compound
{
    protected function getConstraints(array $options): array
    {
        return [
            new Sequentially([
                new Type('string', message: 'La référence est un ULID.'),
                new NotBlank(message: 'La référence ne peut pas être vide.'),
                new Ulid(message: 'La référence {{ value }} n’est pas un ULID.'),
            ]),
        ];
    }
}
