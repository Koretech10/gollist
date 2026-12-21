<?php

declare(strict_types=1);

namespace App\Domain\User\Command;

use Symfony\Component\Validator\Constraints\NotBlank;
use Symfony\Component\Validator\Constraints\Ulid;

/**
 * Note l’usage d’un jeton de session, qui repousse son expiration.
 */
readonly class RecordAccessTokenUseCommand
{
    public function __construct(
        #[NotBlank(message: 'L’identifiant du jeton de session ne peut pas être vide.')]
        #[Ulid(message: 'L’identifiant du jeton de session « {{ value }} » n’est pas un ULID.')]
        public string $accessTokenId,
    ) {
    }
}
