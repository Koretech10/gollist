<?php

declare(strict_types=1);

namespace App\Domain\Sync\Util;

/**
 * Sujets du hub Mercure. Un appareil s’abonne à ceux que son jeton
 * d’abonnement autorise.
 */
readonly class MercureTopics
{
    /** Opérations du foyer : tous les comptes les reçoivent. */
    public const string OPERATIONS = '/api/operations';

    /**
     * Notifications d’un compte, que lui seul reçoit.
     */
    public static function forNotificationsOf(string $userId): string
    {
        return \sprintf('/api/users/%s/notifications', $userId);
    }
}
