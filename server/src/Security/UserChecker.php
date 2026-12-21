<?php

declare(strict_types=1);

namespace App\Security;

use App\Domain\User\Entity\User;
use Symfony\Component\Security\Core\Authentication\Token\TokenInterface;
use Symfony\Component\Security\Core\Exception\CustomUserMessageAccountStatusException;
use Symfony\Component\Security\Core\User\UserCheckerInterface;
use Symfony\Component\Security\Core\User\UserInterface;

/**
 * Refuse un compte désactivé à chaque requête, même avec un jeton encore
 * en base : la désactivation prend effet immédiatement (docs/normes/server.md §9).
 */
readonly class UserChecker implements UserCheckerInterface
{
    public function checkPreAuth(UserInterface $user, ?TokenInterface $token = null): void
    {
        if (!$user instanceof User || $user->isActive()) {
            return;
        }

        throw new CustomUserMessageAccountStatusException('Ce compte est désactivé.');
    }

    public function checkPostAuth(UserInterface $user, ?TokenInterface $token = null): void
    {
    }
}
