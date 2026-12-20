<?php

declare(strict_types=1);

namespace App\Domain\Sync\ValueObject;

/**
 * Valeur écrite dans un champ synchronisé : la valeur elle-même, son
 * horodatage et l’auteur qui l’a écrite. C’est ce que comparent les règles
 * de détection des écrasements (OverwriteDetector).
 */
readonly class FieldWrite
{
    /**
     * @param string|int|float|bool|null $value  valeur du champ, telle que
     *                                           la transporte une opération
     * @param string                     $author identifiant de l’utilisateur
     *                                           qui a écrit cette valeur
     */
    public function __construct(
        private string|int|float|bool|null $value,
        private Hlc $hlc,
        private string $author,
    ) {
    }

    public function getValue(): string|int|float|bool|null
    {
        return $this->value;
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
