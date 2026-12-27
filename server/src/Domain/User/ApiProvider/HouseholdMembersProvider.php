<?php

declare(strict_types=1);

namespace App\Domain\User\ApiProvider;

use ApiPlatform\Metadata\Operation as ApiPlatformOperation;
use ApiPlatform\State\ProviderInterface;
use App\Domain\User\ApiResource\HouseholdMembers;
use App\Domain\User\Query\GetHouseholdMembersQuery;
use App\Messenger\QueryBusTrait;
use Symfony\Component\DependencyInjection\Attribute\Target;
use Symfony\Component\Messenger\MessageBusInterface;

/**
 * @implements ProviderInterface<HouseholdMembers>
 */
readonly class HouseholdMembersProvider implements ProviderInterface
{
    use QueryBusTrait;

    public function __construct(
        #[Target('query.bus')]
        private MessageBusInterface $queryBus,
    ) {
    }

    public function provide(ApiPlatformOperation $operation, array $uriVariables = [], array $context = []): HouseholdMembers
    {
        $householdMembers = $this->query(new GetHouseholdMembersQuery());
        \assert($householdMembers instanceof HouseholdMembers);

        return $householdMembers;
    }
}
