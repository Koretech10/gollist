<?php

declare(strict_types=1);

namespace App\Domain\User\Util;

/**
 * Empreinte d’un jeton de session, seule forme sous laquelle il est stocké.
 * Un jeton est long et aléatoire : un hachage rapide suffit, contrairement à
 * un mot de passe, et permet de le retrouver par son empreinte.
 */
readonly class AccessTokenHasher
{
    public function hash(#[\SensitiveParameter] string $plainToken): string
    {
        return \hash('sha256', $plainToken);
    }
}
