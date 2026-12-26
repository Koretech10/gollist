<?php

declare(strict_types=1);

namespace App\Domain\ShoppingList\Entity;

use App\Doctrine\Type\HlcType;
use App\Domain\Sync\Exception\UnknownSyncFieldException;
use App\Domain\Sync\Interface\SyncedEntityInterface;
use App\Domain\Sync\ValueObject\Hlc;
use App\Domain\User\Entity\User;
use App\Repository\ShoppingList\ItemRepository;
use App\Validator\Sync\SyncedBoolean;
use App\Validator\Sync\SyncedPosition;
use App\Validator\Sync\SyncedReference;
use App\Validator\Sync\SyncedText;
use Doctrine\ORM\Mapping\Column;
use Doctrine\ORM\Mapping\Entity;
use Doctrine\ORM\Mapping\GeneratedValue;
use Doctrine\ORM\Mapping\Id;
use Doctrine\ORM\Mapping\JoinColumn;
use Doctrine\ORM\Mapping\ManyToOne;

/**
 * Une ligne de la liste (F04). Sa liste est fixée à la création ; sa
 * catégorie change quand l’article est déplacé (F06). checkedBy, checkedAt
 * et updatedBy servent à l’affichage : ils suivent le champ qu’ils
 * décrivent et n’ont pas de HLC propre.
 */
#[Entity(repositoryClass: ItemRepository::class)]
class Item implements SyncedEntityInterface
{
    #[Id]
    #[Column(length: 26)]
    #[GeneratedValue(strategy: 'NONE')]
    private string $id;

    /** La purge d’une liste emporte ses articles. */
    #[ManyToOne]
    #[JoinColumn(nullable: false, onDelete: 'CASCADE')]
    private ShoppingList $shoppingList;

    #[ManyToOne]
    #[JoinColumn(nullable: false)]
    private Category $category;

    #[Column(type: HlcType::NAME)]
    private Hlc $categoryHlc;

    /** La ligne entière, quantités comprises. */
    #[Column(length: 255)]
    private string $label;

    #[Column(type: HlcType::NAME)]
    private Hlc $labelHlc;

    #[Column]
    private bool $isChecked = false;

    #[Column(type: HlcType::NAME)]
    private Hlc $isCheckedHlc;

    #[ManyToOne]
    private ?User $checkedBy = null;

    #[Column(nullable: true)]
    private ?\DateTimeImmutable $checkedAt = null;

    #[ManyToOne]
    #[JoinColumn(nullable: false)]
    private User $updatedBy;

    /** Clé d’indexation fractionnaire, triée dans l’ordre binaire (CLAUDE.md §7). */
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
        ShoppingList $shoppingList,
        Category $category,
        string $label,
        string $position,
        User $createdBy,
        Hlc $createdHlc,
    ) {
        $this->id = $id;
        $this->shoppingList = $shoppingList;
        $this->category = $category;
        $this->categoryHlc = $createdHlc;
        $this->label = $label;
        $this->labelHlc = $createdHlc;
        $this->isCheckedHlc = $createdHlc;
        $this->updatedBy = $createdBy;
        $this->position = $position;
        $this->positionHlc = $createdHlc;
    }

    public static function getEntityType(): string
    {
        return 'Item';
    }

    public static function getSyncedFields(): array
    {
        return [
            'category',
            'label',
            'isChecked',
            'position',
        ];
    }

    public static function getValueConstraints(): array
    {
        return [
            'shoppingList' => new SyncedReference(),
            'category' => new SyncedReference(),
            'label' => new SyncedText(),
            'isChecked' => new SyncedBoolean(),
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
            'category' => $this->category->getId(),
            'label' => $this->label,
            'isChecked' => $this->isChecked,
            'position' => $this->position,
            default => throw UnknownSyncFieldException::forEntityTypeAndField(self::getEntityType(), $field),
        };
    }

    public function getFieldHlc(string $field): Hlc
    {
        return match ($field) {
            'category' => $this->categoryHlc,
            'label' => $this->labelHlc,
            'isChecked' => $this->isCheckedHlc,
            'position' => $this->positionHlc,
            default => throw UnknownSyncFieldException::forEntityTypeAndField(self::getEntityType(), $field),
        };
    }

    public function getShoppingList(): ShoppingList
    {
        return $this->shoppingList;
    }

    public function getCategory(): Category
    {
        return $this->category;
    }

    public function getCategoryHlc(): Hlc
    {
        return $this->categoryHlc;
    }

    public function setCategory(Category $category, Hlc $categoryHlc): void
    {
        $this->category = $category;
        $this->categoryHlc = $categoryHlc;
    }

    public function getLabel(): string
    {
        return $this->label;
    }

    public function getLabelHlc(): Hlc
    {
        return $this->labelHlc;
    }

    public function setLabel(string $label, Hlc $labelHlc): void
    {
        $this->label = $label;
        $this->labelHlc = $labelHlc;
    }

    public function isChecked(): bool
    {
        return $this->isChecked;
    }

    public function getIsCheckedHlc(): Hlc
    {
        return $this->isCheckedHlc;
    }

    public function getCheckedBy(): ?User
    {
        return $this->checkedBy;
    }

    public function getCheckedAt(): ?\DateTimeImmutable
    {
        return $this->checkedAt;
    }

    /**
     * Coche l’article : « coché par Marie » nomme l’auteur de ce cochage.
     */
    public function check(Hlc $isCheckedHlc, User $checkedBy, \DateTimeImmutable $checkedAt): void
    {
        $this->isChecked = true;
        $this->isCheckedHlc = $isCheckedHlc;
        $this->checkedBy = $checkedBy;
        $this->checkedAt = $checkedAt;
    }

    public function uncheck(Hlc $isCheckedHlc): void
    {
        $this->isChecked = false;
        $this->isCheckedHlc = $isCheckedHlc;
        $this->checkedBy = null;
        $this->checkedAt = null;
    }

    public function getUpdatedBy(): User
    {
        return $this->updatedBy;
    }

    public function setUpdatedBy(User $updatedBy): void
    {
        $this->updatedBy = $updatedBy;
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
