<?php

declare(strict_types=1);

namespace App\Domain\Sync\Entity;

use App\Doctrine\Type\HlcType;
use App\Domain\Sync\Enum\OperationKind;
use App\Domain\Sync\ValueObject\Hlc;
use App\Domain\User\Entity\User;
use App\Repository\Sync\OperationRepository;
use Doctrine\DBAL\Types\Types;
use Doctrine\ORM\Mapping\Column;
use Doctrine\ORM\Mapping\Entity;
use Doctrine\ORM\Mapping\GeneratedValue;
use Doctrine\ORM\Mapping\Id;
use Doctrine\ORM\Mapping\JoinColumn;
use Doctrine\ORM\Mapping\ManyToOne;

/**
 * Une opération du journal de synchronisation, telle qu’un appareil l’a
 * envoyée. Son id, généré par l’appareil, la rend idempotente : une
 * opération renvoyée après une coupure est reconnue et n’est pas
 * enregistrée une seconde fois.
 */
#[Entity(repositoryClass: OperationRepository::class)]
class Operation
{
    #[Id]
    #[Column(length: 26)]
    #[GeneratedValue(strategy: 'NONE')]
    private string $id;

    /** Commun aux opérations d’une même action de l’utilisateur (F13). */
    #[Column(length: 26)]
    private string $actionId;

    #[Column(length: 26)]
    private string $deviceId;

    #[ManyToOne]
    #[JoinColumn(nullable: false)]
    private User $author;

    #[Column(length: 10, enumType: OperationKind::class)]
    private OperationKind $kind;

    /** Type de l’entité dans le protocole (SyncedEntityInterface::getEntityType()). */
    #[Column(length: 20)]
    private string $entityType;

    #[Column(length: 26)]
    private string $entityId;

    /** Champ modifié, pour une modification seulement. */
    #[Column(length: 50, nullable: true)]
    private ?string $field;

    /**
     * Nouvelle valeur du champ, objet complet pour une création, rien pour
     * une suppression.
     */
    #[Column(type: Types::JSON, nullable: true)]
    private mixed $value;

    /** Unique : l’auteur d’une valeur se lit dans l’opération qui porte son HLC (CLAUDE.md §7). */
    #[Column(type: HlcType::NAME, unique: true)]
    private Hlc $hlc;

    #[Column(type: HlcType::NAME, nullable: true)]
    private ?Hlc $previousHlc;

    /**
     * Ordre dans lequel le serveur a enregistré les opérations : un
     * appareil rattrape celles qui suivent le dernier numéro qu’il connaît.
     */
    #[Column(type: Types::BIGINT, unique: true)]
    private int $serverSequence;

    public function __construct(
        string $id,
        string $actionId,
        string $deviceId,
        User $author,
        OperationKind $kind,
        string $entityType,
        string $entityId,
        ?string $field,
        mixed $value,
        Hlc $hlc,
        ?Hlc $previousHlc,
        int $serverSequence,
    ) {
        $this->id = $id;
        $this->actionId = $actionId;
        $this->deviceId = $deviceId;
        $this->author = $author;
        $this->kind = $kind;
        $this->entityType = $entityType;
        $this->entityId = $entityId;
        $this->field = $field;
        $this->value = $value;
        $this->hlc = $hlc;
        $this->previousHlc = $previousHlc;
        $this->serverSequence = $serverSequence;
    }

    public function getId(): string
    {
        return $this->id;
    }

    public function getActionId(): string
    {
        return $this->actionId;
    }

    public function getDeviceId(): string
    {
        return $this->deviceId;
    }

    public function getAuthor(): User
    {
        return $this->author;
    }

    public function getKind(): OperationKind
    {
        return $this->kind;
    }

    public function getEntityType(): string
    {
        return $this->entityType;
    }

    public function getEntityId(): string
    {
        return $this->entityId;
    }

    public function getField(): ?string
    {
        return $this->field;
    }

    public function getValue(): mixed
    {
        return $this->value;
    }

    public function getHlc(): Hlc
    {
        return $this->hlc;
    }

    public function getPreviousHlc(): ?Hlc
    {
        return $this->previousHlc;
    }

    public function getServerSequence(): int
    {
        return $this->serverSequence;
    }
}
