<?php

declare(strict_types=1);

namespace App\Domain\Sync\Exception;

use Psr\Log\LogLevel;
use Symfony\Component\HttpKernel\Attribute\WithLogLevel;

/**
 * Situation prévue (une longue absence), pas une panne : elle n’a pas sa
 * place parmi les erreurs du journal du serveur.
 */
#[WithLogLevel(LogLevel::INFO)]
class FullResyncRequiredException extends \Exception
{
    public static function forLastKnownSequence(int $lastKnownSequence): self
    {
        return new self(\sprintf('Le journal conservé ne permet pas de rattraper depuis le numéro de séquence %d : une resynchronisation complète est nécessaire.', $lastKnownSequence));
    }
}
