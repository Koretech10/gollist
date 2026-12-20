<?php

declare(strict_types=1);

namespace App\Domain\User\Command;

use App\Domain\User\Enum\UserRole;

readonly class CreateUserCommand
{
    /**
     * @param non-empty-string $username
     */
    public function __construct(
        public string $username,
        public string $name,
        #[\SensitiveParameter]
        public string $plainPassword,
        public UserRole $role,
    ) {
    }
}
