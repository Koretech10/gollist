<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiProvider;

use ApiPlatform\Metadata\Operation as ApiPlatformOperation;
use ApiPlatform\State\ProviderInterface;
use App\Domain\Sync\ApiResource\SubscriptionToken;
use App\Domain\Sync\Util\MercureTopics;
use App\Domain\User\Entity\User;
use Symfony\Bundle\SecurityBundle\Security;
use Symfony\Component\Clock\ClockInterface;
use Symfony\Component\Mercure\HubInterface;
use Symfony\Component\Mercure\Jwt\Grant;

/**
 * @implements ProviderInterface<SubscriptionToken>
 */
readonly class SubscriptionTokenProvider implements ProviderInterface
{
    /**
     * Un jeton ne se révoque pas : sa durée borne aussi le temps pendant
     * lequel un compte désactivé reçoit encore le flux.
     */
    private const string LIFETIME = '+10 minutes';

    public function __construct(
        private Security $security,
        private HubInterface $hub,
        private ClockInterface $clock,
    ) {
    }

    public function provide(ApiPlatformOperation $operation, array $uriVariables = [], array $context = []): SubscriptionToken
    {
        $currentUser = $this->security->getUser();
        \assert($currentUser instanceof User);
        $tokenFactory = $this->hub->getFactory();
        \assert(null !== $tokenFactory);

        $topics = [MercureTopics::OPERATIONS, MercureTopics::forNotificationsOf($currentUser->getId())];
        $issuedAt = $this->clock->now();
        $expiresAt = $issuedAt->modify(self::LIFETIME);

        return new SubscriptionToken(
            token: $tokenFactory->create(
                [new Grant([Grant::ACTION_SUBSCRIBE], $topics)],
                ['iat' => $issuedAt, 'exp' => $expiresAt],
            ),
            expiresAt: $expiresAt,
            topics: $topics,
        );
    }
}
