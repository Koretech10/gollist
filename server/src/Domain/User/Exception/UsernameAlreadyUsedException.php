<?php

declare(strict_types=1);

namespace App\Domain\User\Exception;

class UsernameAlreadyUsedException extends \Exception
{
    public static function forUsername(string $username): self
    {
        return new self(\sprintf('L’identifiant « %s » est déjà utilisé par un autre compte.', $username));
    }
}
