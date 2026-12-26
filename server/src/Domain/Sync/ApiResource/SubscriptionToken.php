<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiResource;

use ApiPlatform\Metadata\ApiResource;
use ApiPlatform\Metadata\Get;
use App\Domain\Sync\ApiProvider\SubscriptionTokenProvider;

/**
 * Jeton d’abonnement au hub Mercure (/.well-known/mercure), envoyé dans
 * l’en-tête Authorization: Bearer. Le hub coupe la connexion à son
 * expiration : l’appareil en demande un autre, se réabonne, puis rattrape
 * ce qu’il a manqué entre-temps.
 */
#[ApiResource(
    operations: [
        new Get(
            uriTemplate: '/subscription-token',
            security: "is_granted('ROLE_USER')",
            name: 'api.sync.get_subscription_token',
            provider: SubscriptionTokenProvider::class,
        ),
    ],
)]
readonly class SubscriptionToken
{
    /**
     * @param list<string> $topics sujets auxquels s’abonner (paramètre match)
     */
    public function __construct(
        public string $token,
        public \DateTimeImmutable $expiresAt,
        public array $topics,
    ) {
    }
}
