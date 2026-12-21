<?php

declare(strict_types=1);

namespace App\Domain\User\Command;

use App\Domain\User\Entity\User;
use App\Domain\User\Enum\UserRole;
use Symfony\Bridge\Doctrine\Validator\Constraints\UniqueEntity;
use Symfony\Component\Validator\Constraints\NotBlank;

#[UniqueEntity(
    fields: ['username'],
    message: 'L’identifiant « {{ value }} » est déjà utilisé par un autre compte.',
    entityClass: User::class,
)]
readonly class CreateUserCommand
{
    public function __construct(
        #[NotBlank(message: 'L’identifiant ne peut pas être vide.', normalizer: 'trim')]
        public string $username,
        #[NotBlank(message: 'Le nom ne peut pas être vide.', normalizer: 'trim')]
        public string $name,
        #[\SensitiveParameter]
        #[NotBlank(message: 'Le mot de passe ne peut pas être vide.')]
        public string $plainPassword,
        public UserRole $role,
    ) {
    }
}
