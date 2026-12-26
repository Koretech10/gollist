<?php

declare(strict_types=1);

namespace App\Validator\Sync;

use Symfony\Component\Validator\Constraints\Compound;
use Symfony\Component\Validator\Constraints\Length;
use Symfony\Component\Validator\Constraints\NotBlank;
use Symfony\Component\Validator\Constraints\Regex;
use Symfony\Component\Validator\Constraints\Sequentially;
use Symfony\Component\Validator\Constraints\Type;

/**
 * Clé d’indexation fractionnaire générée par le client : le serveur vérifie
 * ses caractères, sans l’interpréter (CLAUDE.md §7).
 */
#[\Attribute(\Attribute::TARGET_PROPERTY)]
class SyncedPosition extends Compound
{
    /** Longueur des colonnes position des entités synchronisées. */
    public const int MAX_LENGTH = 255;

    protected function getConstraints(array $options): array
    {
        return [
            new Sequentially([
                new Type('string', message: 'La position est un texte.'),
                new NotBlank(message: 'La position ne peut pas être vide.'),
                new Length(max: self::MAX_LENGTH, maxMessage: 'La position dépasse {{ limit }} caractères.'),
                new Regex(pattern: '/^[0-9A-Za-z]+$/D', message: 'La position ne contient que des chiffres et des lettres ASCII.'),
            ]),
        ];
    }
}
