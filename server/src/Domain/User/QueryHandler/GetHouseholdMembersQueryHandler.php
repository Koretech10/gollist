<?php

declare(strict_types=1);

namespace App\Domain\User\QueryHandler;

use App\Domain\User\ApiResource\HouseholdMember;
use App\Domain\User\ApiResource\HouseholdMembers;
use App\Domain\User\Query\GetHouseholdMembersQuery;
use App\Repository\User\UserRepository;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;

#[AsMessageHandler]
readonly class GetHouseholdMembersQueryHandler
{
    public function __construct(
        private UserRepository $userRepository,
    ) {
    }

    public function __invoke(GetHouseholdMembersQuery $query): HouseholdMembers
    {
        $householdMembers = [];
        foreach ($this->userRepository->findBy([], ['id' => 'ASC']) as $user) {
            $householdMembers[] = HouseholdMember::fromUser($user);
        }

        return new HouseholdMembers($householdMembers);
    }
}
