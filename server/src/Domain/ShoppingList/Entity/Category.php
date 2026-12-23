<?php

declare(strict_types=1);

namespace App\Domain\ShoppingList\Entity;

use App\Doctrine\Type\HlcType;
use App\Domain\Sync\Interface\SyncedEntityInterface;
use App\Domain\Sync\ValueObject\Hlc;
use Doctrine\ORM\Mapping\Column;
use Doctrine\ORM\Mapping\Entity;
use Doctrine\ORM\Mapping\GeneratedValue;
use Doctrine\ORM\Mapping\Id;
use Doctrine\ORM\Mapping\JoinColumn;
use Doctrine\ORM\Mapping\ManyToOne;
use Doctrine\ORM\Mapping\UniqueConstraint;

/**
 * Catégorie propre à une liste (F03). Sa liste et isDefault sont fixés à la
 * création : ils ne sont pas synchronisables et n’ont donc pas de HLC.
 */
#[Entity]
// Clé référencée par celle de item (ItemCategoryForeignKeyListener) : un
// article n’est rangé que dans une catégorie de sa propre liste.
#[UniqueConstraint(columns: ['id', 'shopping_list_id'])]
class Category implements SyncedEntityInterface
{
    #[Id]
    #[Column(length: 26)]
    #[GeneratedValue(strategy: 'NONE')]
    private string $id;

    /** La purge d’une liste emporte ses catégories. */
    #[ManyToOne]
    #[JoinColumn(nullable: false, onDelete: 'CASCADE')]
    private ShoppingList $shoppingList;

    #[Column(length: 255)]
    private string $name;

    #[Column(type: HlcType::NAME)]
    private Hlc $nameHlc;

    /** Clé d’indexation fractionnaire, triée dans l’ordre binaire (CLAUDE.md §7). */
    #[Column(length: 255, options: ['collation' => 'C'])]
    private string $position;

    #[Column(type: HlcType::NAME)]
    private Hlc $positionHlc;

    /** Vrai pour « Sans catégorie ». */
    #[Column]
    private bool $isDefault;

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
        ShoppingList $shoppingList,
        string $name,
        string $position,
        bool $isDefault,
        Hlc $createdHlc,
    ) {
        $this->id = $id;
        $this->shoppingList = $shoppingList;
        $this->name = $name;
        $this->nameHlc = $createdHlc;
        $this->position = $position;
        $this->positionHlc = $createdHlc;
        $this->isDefault = $isDefault;
    }

    public static function getEntityType(): string
    {
        return 'Category';
    }

    public function getId(): string
    {
        return $this->id;
    }

    public function getShoppingList(): ShoppingList
    {
        return $this->shoppingList;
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

    public function isDefault(): bool
    {
        return $this->isDefault;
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
