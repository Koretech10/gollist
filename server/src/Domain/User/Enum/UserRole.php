<?php

declare(strict_types=1);

namespace App\Domain\User\Enum;

/**
 * Rôle d’un compte (docs/normes/server.md §9). ROLE_ADMIN inclut ROLE_USER
 * par la hiérarchie des rôles de config/packages/security.yaml.
 */
enum UserRole: string
{
    case ROLE_USER = 'ROLE_USER';
    case ROLE_ADMIN = 'ROLE_ADMIN';
}
