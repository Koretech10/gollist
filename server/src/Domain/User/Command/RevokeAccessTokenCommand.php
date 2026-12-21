<?php

declare(strict_types=1);

namespace App\Domain\User\Command;

use Symfony\Component\Validator\Constraints\NotBlank;

/**
 * Déconnexion d’un appareil : le jeton de session qu’il a envoyé est
 * supprimé et ne sera plus accepté.
 */
readonly class RevokeAccessTokenCommand
{
    public function __construct(
        #[\SensitiveParameter]
        #[NotBlank(message: 'Le jeton de session ne peut pas être vide.')]
        public string $plainToken,
    ) {
    }
}
