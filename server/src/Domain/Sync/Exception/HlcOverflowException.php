<?php

declare(strict_types=1);

namespace App\Domain\Sync\Exception;

/**
 * Le HLC suivant ne tient plus dans le format du protocole (CLAUDE.md §7).
 */
class HlcOverflowException extends \Exception
{
    public static function forMilliseconds(int $milliseconds): self
    {
        return new self(\sprintf('Aucun HLC ne peut porter l’horodatage %d : il ne tient plus sur 13 chiffres.', $milliseconds));
    }
}
