<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiProvider;

use ApiPlatform\Metadata\Operation as ApiPlatformOperation;
use ApiPlatform\State\ProviderInterface;
use App\Domain\Sync\ApiResource\UnreadNotifications;
use App\Domain\Sync\Query\GetUnreadNotificationsQuery;
use App\Domain\User\Entity\User;
use App\Messenger\QueryBusTrait;
use Symfony\Bundle\SecurityBundle\Security;
use Symfony\Component\DependencyInjection\Attribute\Target;
use Symfony\Component\Messenger\MessageBusInterface;

/**
 * @implements ProviderInterface<UnreadNotifications>
 */
readonly class UnreadNotificationsProvider implements ProviderInterface
{
    use QueryBusTrait;

    public function __construct(
        private Security $security,
        #[Target('query.bus')]
        private MessageBusInterface $queryBus,
    ) {
    }

    public function provide(ApiPlatformOperation $operation, array $uriVariables = [], array $context = []): UnreadNotifications
    {
        $currentUser = $this->security->getUser();
        \assert($currentUser instanceof User);

        $unreadNotifications = $this->query(new GetUnreadNotificationsQuery(recipientId: $currentUser->getId()));
        \assert($unreadNotifications instanceof UnreadNotifications);

        return $unreadNotifications;
    }
}
