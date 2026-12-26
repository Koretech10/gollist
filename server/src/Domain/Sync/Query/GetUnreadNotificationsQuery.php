<?php

declare(strict_types=1);

namespace App\Domain\Sync\Query;

/**
 * Notifications non lues d’un compte.
 */
readonly class GetUnreadNotificationsQuery
{
    public function __construct(
        public string $recipientId,
    ) {
    }
}
