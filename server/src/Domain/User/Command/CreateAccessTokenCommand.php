<?php

declare(strict_types=1);

namespace App\Domain\User\Command;

use Symfony\Component\Validator\Constraints\NotBlank;
use Symfony\Component\Validator\Constraints\Ulid;

/**
 * Ouvre une session pour un compte dont le pare-feu a vérifié l’identifiant
 * et le mot de passe. Le jeton en clair est généré par l’appelant, qui le
 * transmet à l’appareil : le serveur n’en garde que l’empreinte.
 */
readonly class CreateAccessTokenCommand
{
    public function __construct(
        #[NotBlank(message: 'L’identifiant du compte ne peut pas être vide.')]
        #[Ulid(message: 'L’identifiant du compte « {{ value }} » n’est pas un ULID.')]
        public string $userId,
        #[\SensitiveParameter]
        #[NotBlank(message: 'Le jeton de session ne peut pas être vide.')]
        public string $plainToken,
    ) {
    }
}
