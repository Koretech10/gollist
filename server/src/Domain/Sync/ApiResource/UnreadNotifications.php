<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiResource;

use ApiPlatform\Metadata\ApiResource;
use ApiPlatform\Metadata\Get;
use App\Domain\Sync\ApiProvider\UnreadNotificationsProvider;

/**
 * Notifications non lues du compte connecté : un appareil hors ligne
 * pendant leur publication par Mercure les retrouve ici.
 */
#[ApiResource(
    operations: [
        new Get(
            uriTemplate: '/notifications',
            // Une clé vide (field, previousHlc…) reste présente, à null.
            normalizationContext: ['skip_null_values' => false],
            security: "is_granted('ROLE_USER')",
            name: 'api.sync.get_unread_notifications',
            provider: UnreadNotificationsProvider::class,
        ),
    ],
)]
readonly class UnreadNotifications
{
    /**
     * @param list<OverwriteNotification> $notifications de la plus ancienne à la plus récente
     */
    public function __construct(
        public array $notifications,
    ) {
    }
}
