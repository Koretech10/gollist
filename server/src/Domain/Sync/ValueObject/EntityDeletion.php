<?php

declare(strict_types=1);

namespace App\Domain\Sync\ValueObject;

/**
 * Suppression d’une entité synchronisée : son horodatage et l’auteur qui
 * l’a faite. C’est ce que lui opposent les règles de détection des
 * écrasements (OverwriteDetector).
 */
readonly class EntityDeletion
{
    /**
     * @param string $author identifiant de l’utilisateur qui a supprimé
     *                       l’entité
     */
    public function __construct(
        private Hlc $hlc,
        private string $author,
    ) {
    }

    public function getHlc(): Hlc
    {
        return $this->hlc;
    }

    public function getAuthor(): string
    {
        return $this->author;
    }
}
