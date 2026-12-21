<?php

declare(strict_types=1);

namespace App\Domain\User\Exception;

class UserNotFoundException extends \Exception
{
    public static function forId(string $userId): self
    {
        return new self(\sprintf('Aucun compte ne porte l’identifiant « %s ».', $userId));
    }
}
