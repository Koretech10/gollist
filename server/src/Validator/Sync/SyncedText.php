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
 * Texte saisi par l’utilisateur (nom, libellé), transporté dans la value
 * d’une opération.
 */
#[\Attribute(\Attribute::TARGET_PROPERTY)]
class SyncedText extends Compound
{
    /** Longueur des colonnes de texte des entités synchronisées. */
    public const int MAX_LENGTH = 255;

    protected function getConstraints(array $options): array
    {
        return [
            new Sequentially([
                new Type('string', message: 'La valeur est un texte.'),
                new NotBlank(message: 'Le texte ne peut pas être vide.', normalizer: 'trim'),
                new Length(max: self::MAX_LENGTH, maxMessage: 'Le texte dépasse {{ limit }} caractères.'),
                // Un caractère nul est valide en JSON, mais PostgreSQL le refuse.
                new Regex(pattern: '/\x00/', message: 'Le texte contient un caractère nul.', match: false),
            ]),
        ];
    }
}
