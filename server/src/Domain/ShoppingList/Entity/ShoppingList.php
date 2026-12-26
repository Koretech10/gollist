<?php

declare(strict_types=1);

namespace App\Domain\ShoppingList\Entity;

use App\Doctrine\Type\HlcType;
use App\Domain\Sync\Exception\UnknownSyncFieldException;
use App\Domain\Sync\Interface\SyncedEntityInterface;
use App\Domain\Sync\ValueObject\Hlc;
use App\Repository\ShoppingList\ShoppingListRepository;
use App\Validator\Sync\SyncedBoolean;
use App\Validator\Sync\SyncedPosition;
use App\Validator\Sync\SyncedText;
use Doctrine\ORM\Mapping\Column;
use Doctrine\ORM\Mapping\Entity;
use Doctrine\ORM\Mapping\GeneratedValue;
use Doctrine\ORM\Mapping\Id;

/**
 * Une liste de courses (F01). Chaque champ synchronisé porte le HLC de sa
 * valeur ; une liste supprimée garde sa ligne comme pierre tombale jusqu’à
 * la purge à 90 jours (CLAUDE.md §7).
 */
#[Entity(repositoryClass: ShoppingListRepository::class)]
class ShoppingList implements SyncedEntityInterface
{
    #[Id]
    #[Column(length: 26)]
    #[GeneratedValue(strategy: 'NONE')]
    private string $id;

    #[Column(length: 255)]
    private string $name;

    #[Column(type: HlcType::NAME)]
    private Hlc $nameHlc;

    #[Column]
    private bool $isArchived = false;

    #[Column(type: HlcType::NAME)]
    private Hlc $isArchivedHlc;

    /**
     * Clé d’indexation fractionnaire, générée par le client et triée dans
     * l’ordre binaire, comme String.compareTo() en Dart (CLAUDE.md §7).
     */
    #[Column(length: 255, options: ['collation' => 'C'])]
    private string $position;

    #[Column(type: HlcType::NAME)]
    private Hlc $positionHlc;

    /** Heure du serveur à la suppression : elle date la purge. */
    #[Column(nullable: true)]
    private ?\DateTimeImmutable $deletedAt = null;

    #[Column(type: HlcType::NAME, nullable: true)]
    private ?Hlc $deletedHlc = null;

    /**
     * @param Hlc $createdHlc HLC de l’opération de création, celui de
     *                        chaque champ tant qu’il n’est pas modifié
     */
    public function __construct(
        string $id,
        string $name,
        string $position,
        Hlc $createdHlc,
    ) {
        $this->id = $id;
        $this->name = $name;
        $this->nameHlc = $createdHlc;
        $this->isArchivedHlc = $createdHlc;
        $this->position = $position;
        $this->positionHlc = $createdHlc;
    }

    public static function getEntityType(): string
    {
        return 'ShoppingList';
    }

    public static function getSyncedFields(): array
    {
        return [
            'name',
            'isArchived',
            'position',
        ];
    }

    public static function getValueConstraints(): array
    {
        return [
            'name' => new SyncedText(),
            'isArchived' => new SyncedBoolean(),
            'position' => new SyncedPosition(),
        ];
    }

    public function getId(): string
    {
        return $this->id;
    }

    public function getFieldValue(string $field): string|bool
    {
        return match ($field) {
            'name' => $this->name,
            'isArchived' => $this->isArchived,
            'position' => $this->position,
            default => throw UnknownSyncFieldException::forEntityTypeAndField(self::getEntityType(), $field),
        };
    }

    public function getFieldHlc(string $field): Hlc
    {
        return match ($field) {
            'name' => $this->nameHlc,
            'isArchived' => $this->isArchivedHlc,
            'position' => $this->positionHlc,
            default => throw UnknownSyncFieldException::forEntityTypeAndField(self::getEntityType(), $field),
        };
    }

    public function getName(): string
    {
        return $this->name;
    }

    public function getNameHlc(): Hlc
    {
        return $this->nameHlc;
    }

    public function setName(string $name, Hlc $nameHlc): void
    {
        $this->name = $name;
        $this->nameHlc = $nameHlc;
    }

    public function isArchived(): bool
    {
        return $this->isArchived;
    }

    public function getIsArchivedHlc(): Hlc
    {
        return $this->isArchivedHlc;
    }

    public function setIsArchived(bool $isArchived, Hlc $isArchivedHlc): void
    {
        $this->isArchived = $isArchived;
        $this->isArchivedHlc = $isArchivedHlc;
    }

    public function getPosition(): string
    {
        return $this->position;
    }

    public function getPositionHlc(): Hlc
    {
        return $this->positionHlc;
    }

    public function setPosition(string $position, Hlc $positionHlc): void
    {
        $this->position = $position;
        $this->positionHlc = $positionHlc;
    }

    public function getDeletedAt(): ?\DateTimeImmutable
    {
        return $this->deletedAt;
    }

    public function getDeletedHlc(): ?Hlc
    {
        return $this->deletedHlc;
    }

    public function isDeleted(): bool
    {
        return null !== $this->deletedAt;
    }

    public function delete(\DateTimeImmutable $deletedAt, Hlc $deletedHlc): void
    {
        $this->deletedAt = $deletedAt;
        $this->deletedHlc = $deletedHlc;
    }
}
