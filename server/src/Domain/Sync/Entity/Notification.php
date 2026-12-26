<?php

declare(strict_types=1);

namespace App\Domain\Sync\Entity;

use App\Domain\User\Entity\User;
use App\Repository\Sync\NotificationRepository;
use Doctrine\ORM\Mapping\Column;
use Doctrine\ORM\Mapping\Entity;
use Doctrine\ORM\Mapping\GeneratedValue;
use Doctrine\ORM\Mapping\Id;
use Doctrine\ORM\Mapping\JoinColumn;
use Doctrine\ORM\Mapping\ManyToOne;

/**
 * Avertit l’auteur d’une modification qu’une autre, concurrente, l’a
 * écrasée (F08). L’article, le champ, les deux valeurs et l’auteur gagnant
 * se lisent dans les deux opérations.
 */
#[Entity(repositoryClass: NotificationRepository::class)]
class Notification
{
    #[Id]
    #[Column(length: 26)]
    #[GeneratedValue(strategy: 'NONE')]
    private string $id;

    #[ManyToOne]
    #[JoinColumn(nullable: false)]
    private User $recipient;

    #[ManyToOne]
    #[JoinColumn(nullable: false)]
    private Operation $overwrittenOperation;

    #[ManyToOne]
    #[JoinColumn(nullable: false)]
    private Operation $winningOperation;

    /** Une notification est conservée jusqu’à sa lecture. */
    #[Column]
    private bool $isRead = false;

    public function __construct(
        string $id,
        Operation $overwrittenOperation,
        Operation $winningOperation,
    ) {
        $this->id = $id;
        $this->recipient = $overwrittenOperation->getAuthor();
        $this->overwrittenOperation = $overwrittenOperation;
        $this->winningOperation = $winningOperation;
    }

    public function getId(): string
    {
        return $this->id;
    }

    public function getRecipient(): User
    {
        return $this->recipient;
    }

    public function getOverwrittenOperation(): Operation
    {
        return $this->overwrittenOperation;
    }

    public function getWinningOperation(): Operation
    {
        return $this->winningOperation;
    }

    public function isRead(): bool
    {
        return $this->isRead;
    }
}
