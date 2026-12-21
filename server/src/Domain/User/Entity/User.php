<?php

declare(strict_types=1);

namespace App\Domain\User\Entity;

use App\Domain\User\Enum\UserRole;
use App\Repository\User\UserRepository;
use Doctrine\ORM\Mapping\Column;
use Doctrine\ORM\Mapping\Entity;
use Doctrine\ORM\Mapping\GeneratedValue;
use Doctrine\ORM\Mapping\Id;
use Doctrine\ORM\Mapping\Table;
use Symfony\Component\Security\Core\User\PasswordAuthenticatedUserInterface;
use Symfony\Component\Security\Core\User\UserInterface;

#[Entity(repositoryClass: UserRepository::class)]
#[Table(name: 'app_user')]
class User implements UserInterface, PasswordAuthenticatedUserInterface
{
    #[Id]
    #[Column(length: 26)]
    #[GeneratedValue(strategy: 'NONE')]
    private string $id;

    #[Column(length: 180, unique: true)]
    private string $username;

    #[Column(length: 255)]
    private string $name;

    #[Column(length: 255)]
    private string $passwordHash;

    #[Column(length: 20, enumType: UserRole::class)]
    private UserRole $role;

    #[Column]
    private bool $isActive = true;

    public function __construct(
        string $id,
        string $username,
        string $name,
        string $passwordHash,
        UserRole $role,
    ) {
        $this->id = $id;
        $this->username = $username;
        $this->name = $name;
        $this->passwordHash = $passwordHash;
        $this->role = $role;
    }

    public function getId(): string
    {
        return $this->id;
    }

    public function getUsername(): string
    {
        return $this->username;
    }

    /**
     * Identifiant de connexion, pour le composant Security.
     */
    public function getUserIdentifier(): string
    {
        // Un compte n’est jamais créé sans identifiant (CreateUserCommand).
        \assert('' !== $this->username);

        return $this->username;
    }

    public function getName(): string
    {
        return $this->name;
    }

    public function getPasswordHash(): string
    {
        return $this->passwordHash;
    }

    /**
     * Mot de passe haché, pour le composant Security.
     */
    public function getPassword(): string
    {
        return $this->passwordHash;
    }

    public function getRole(): UserRole
    {
        return $this->role;
    }

    /**
     * @return list<string>
     */
    public function getRoles(): array
    {
        return [$this->role->value];
    }

    public function isActive(): bool
    {
        return $this->isActive;
    }
}
