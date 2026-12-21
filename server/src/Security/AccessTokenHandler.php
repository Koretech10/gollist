<?php

declare(strict_types=1);

namespace App\Security;

use App\Domain\User\Command\RecordAccessTokenUseCommand;
use App\Domain\User\Entity\AccessToken;
use App\Domain\User\Util\AccessTokenHasher;
use App\Repository\User\AccessTokenRepository;
use Symfony\Component\Clock\ClockInterface;
use Symfony\Component\DependencyInjection\Attribute\Target;
use Symfony\Component\Messenger\MessageBusInterface;
use Symfony\Component\Security\Core\Exception\CustomUserMessageAuthenticationException;
use Symfony\Component\Security\Http\AccessToken\AccessTokenHandlerInterface;
use Symfony\Component\Security\Http\Authenticator\Passport\Badge\UserBadge;

/**
 * Retrouve le compte d’un jeton de session reçu dans l’en-tête
 * `Authorization: Bearer`, par l’empreinte du jeton, et note son usage.
 */
readonly class AccessTokenHandler implements AccessTokenHandlerInterface
{
    public function __construct(
        private AccessTokenRepository $accessTokenRepository,
        private AccessTokenHasher $accessTokenHasher,
        private ClockInterface $clock,
        #[Target('command.bus')]
        private MessageBusInterface $commandBus,
    ) {
    }

    public function getUserBadgeFrom(#[\SensitiveParameter] string $accessToken): UserBadge
    {
        $storedAccessToken = $this->accessTokenRepository->findOneByTokenHash(
            $this->accessTokenHasher->hash($accessToken),
        );

        if (null === $storedAccessToken) {
            throw new CustomUserMessageAuthenticationException('Jeton de session inconnu ou révoqué.');
        }

        $now = $this->clock->now();

        if ($storedAccessToken->isExpiredAt($now)) {
            throw new CustomUserMessageAuthenticationException(\sprintf('Jeton de session expiré après %d jours sans usage.', AccessToken::EXPIRATION_DAYS_WITHOUT_USE));
        }

        if ($storedAccessToken->needsUseRecordAt($now)) {
            $this->commandBus->dispatch(new RecordAccessTokenUseCommand(accessTokenId: $storedAccessToken->getId()));
        }

        $user = $storedAccessToken->getUser();

        return new UserBadge($user->getUserIdentifier(), static fn () => $user);
    }
}
