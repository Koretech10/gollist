<?php

declare(strict_types=1);

namespace App\Validator\Sync;

use Symfony\Component\Validator\Constraint;

/**
 * L’auteur d’une opération est le compte connecté : un lot qui annonce un
 * autre auteur est rejeté (commun.md §2).
 */
#[\Attribute(\Attribute::TARGET_PROPERTY)]
class AuthoredByCurrentUser extends Constraint
{
    public string $message = 'L’opération annonce l’auteur « {{ author }} », qui n’est pas le compte connecté.';
}
