<?php

declare(strict_types=1);

namespace App\Domain\User\ApiResource;

use ApiPlatform\Metadata\ApiResource;
use ApiPlatform\Metadata\Get;
use App\Domain\User\ApiProvider\HouseholdMembersProvider;

/**
 * Tous les comptes de l’instance : une opération ne porte que l’id de son
 * auteur, et l’application affiche son nom ou ses initiales (F05). Un compte
 * désactivé y reste, puisque ses modifications restent.
 */
#[ApiResource(
    operations: [
        new Get(
            uriTemplate: '/users',
            security: "is_granted('ROLE_USER')",
            name: 'api.user.get_household_members',
            provider: HouseholdMembersProvider::class,
        ),
    ],
)]
readonly class HouseholdMembers
{
    /**
     * @param list<HouseholdMember> $users dans l’ordre des id
     */
    public function __construct(
        public array $users,
    ) {
    }
}
