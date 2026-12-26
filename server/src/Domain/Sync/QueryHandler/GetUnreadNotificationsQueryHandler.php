<?php

declare(strict_types=1);

namespace App\Domain\Sync\QueryHandler;

use App\Domain\Sync\ApiResource\OverwriteNotification;
use App\Domain\Sync\ApiResource\UnreadNotifications;
use App\Domain\Sync\Query\GetUnreadNotificationsQuery;
use App\Repository\Sync\NotificationRepository;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;

#[AsMessageHandler]
readonly class GetUnreadNotificationsQueryHandler
{
    public function __construct(
        private NotificationRepository $notificationRepository,
    ) {
    }

    public function __invoke(GetUnreadNotificationsQuery $query): UnreadNotifications
    {
        return new UnreadNotifications(\array_map(
            OverwriteNotification::fromNotification(...),
            $this->notificationRepository->findUnreadByRecipient($query->recipientId),
        ));
    }
}
