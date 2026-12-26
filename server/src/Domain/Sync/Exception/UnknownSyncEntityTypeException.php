<?php

declare(strict_types=1);

namespace App\Domain\Sync\Exception;

class UnknownSyncEntityTypeException extends \Exception
{
    public static function forEntityType(string $entityType): self
    {
        return new self(\sprintf('Le type d’entité « %s » n’est pas synchronisé.', $entityType));
    }
}
