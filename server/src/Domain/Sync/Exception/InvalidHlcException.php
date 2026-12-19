<?php

declare(strict_types=1);

namespace App\Domain\Sync\Exception;

class InvalidHlcException extends \Exception
{
    public static function forFormattedHlc(string $formattedHlc): self
    {
        return new self(\sprintf('HLC invalide : « %s ».', $formattedHlc));
    }

    public static function forMilliseconds(int $milliseconds): self
    {
        return new self(\sprintf('L’horodatage %d d’un HLC doit tenir sur 13 chiffres.', $milliseconds));
    }

    public static function forCounter(int $counter): self
    {
        return new self(\sprintf('Le compteur %d d’un HLC doit tenir sur 4 chiffres.', $counter));
    }

    public static function forDeviceId(string $deviceId): self
    {
        return new self(\sprintf('L’identifiant d’appareil « %s » d’un HLC doit être un ULID.', $deviceId));
    }
}
