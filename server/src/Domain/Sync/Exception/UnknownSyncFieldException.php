<?php

declare(strict_types=1);

namespace App\Domain\Sync\Exception;

class UnknownSyncFieldException extends \Exception
{
    public static function forEntityTypeAndField(string $entityType, string $field): self
    {
        return new self(\sprintf('Le champ « %s » de %s n’est pas synchronisé.', $field, $entityType));
    }
}
