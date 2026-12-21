<?php

declare(strict_types=1);

namespace App\Security;

use App\Domain\User\Util\AccessTokenHasher;
use App\Repository\User\AccessTokenRepository;
use Symfony\Component\Security\Core\Exception\CustomUserMessageAuthenticationException;
use Symfony\Component\Security\Http\AccessToken\AccessTokenHandlerInterface;
use Symfony\Component\Security\Http\Authenticator\Passport\Badge\UserBadge;

/**
 * Retrouve le compte d’un jeton de session reçu dans l’en-tête
 * `Authorization: Bearer`, par l’empreinte du jeton.
 */
readonly class AccessTokenHandler implements AccessTokenHandlerInterface
{
    public function __construct(
        private AccessTokenRepository $accessTokenRepository,
        private AccessTokenHasher $accessTokenHasher,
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

        $user = $storedAccessToken->getUser();

        return new UserBadge($user->getUserIdentifier(), static fn () => $user);
    }
}
