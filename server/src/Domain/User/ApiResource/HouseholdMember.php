<?php

declare(strict_types=1);

namespace App\Domain\User\ApiResource;

use App\Domain\User\Entity\User;

/**
 * Ce que tout le foyer peut savoir d’un compte : ni son identifiant de
 * connexion, ni son rôle.
 */
readonly class HouseholdMember
{
    public function __construct(
        public string $id,
        public string $name,
    ) {
    }

    public static function fromUser(User $user): self
    {
        return new self(id: $user->getId(), name: $user->getName());
    }
}
