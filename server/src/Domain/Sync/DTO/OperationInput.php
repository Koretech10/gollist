<?php

declare(strict_types=1);

namespace App\Domain\Sync\DTO;

use App\Domain\Sync\Enum\OperationKind;
use App\Domain\Sync\Exception\InvalidHlcException;
use App\Domain\Sync\Interface\SyncedEntityInterface;
use App\Domain\Sync\Util\SyncedEntityCatalog;
use App\Domain\Sync\ValueObject\Hlc;
use App\Validator\Sync\AuthoredByCurrentUser;
use App\Validator\Sync\HlcNotTooFarAhead;
use Symfony\Component\Validator\Constraint;
use Symfony\Component\Validator\Constraints\Callback;
use Symfony\Component\Validator\Constraints\Collection;
use Symfony\Component\Validator\Constraints\NotBlank;
use Symfony\Component\Validator\Constraints\Ulid;
use Symfony\Component\Validator\Context\ExecutionContextInterface;

/**
 * Une opération d’un lot envoyé par un appareil, au format du protocole.
 * Ses contraintes vérifient sa forme et le contenu de value, sans lire la
 * base.
 */
readonly class OperationInput
{
    public function __construct(
        #[NotBlank(message: 'L’identifiant de l’opération ne peut pas être vide.')]
        #[Ulid(message: 'L’identifiant de l’opération {{ value }} n’est pas un ULID.')]
        public string $id = '',
        #[NotBlank(message: 'L’identifiant de l’action ne peut pas être vide.')]
        #[Ulid(message: 'L’identifiant de l’action {{ value }} n’est pas un ULID.')]
        public string $actionId = '',
        #[NotBlank(message: 'L’identifiant de l’appareil ne peut pas être vide.')]
        #[Ulid(message: 'L’identifiant de l’appareil {{ value }} n’est pas un ULID.')]
        public string $deviceId = '',
        #[NotBlank(message: 'L’auteur de l’opération ne peut pas être vide.')]
        #[AuthoredByCurrentUser]
        public string $author = '',
        #[NotBlank(message: 'Le genre de l’opération ne peut pas être vide.')]
        public string $kind = '',
        #[NotBlank(message: 'Le type de l’entité ne peut pas être vide.')]
        public string $entityType = '',
        #[NotBlank(message: 'L’identifiant de l’entité ne peut pas être vide.')]
        #[Ulid(message: 'L’identifiant de l’entité {{ value }} n’est pas un ULID.')]
        public string $entityId = '',
        public ?string $field = null,
        public mixed $value = null,
        #[NotBlank(message: 'Le HLC de l’opération ne peut pas être vide.')]
        #[HlcNotTooFarAhead]
        public string $hlc = '',
        public ?string $previousHlc = null,
    ) {
    }

    /**
     * Règles qui dépendent du genre de l’opération, jamais déduit de field
     * ni de value (CLAUDE.md §7).
     */
    #[Callback]
    public function validateAgainstProtocol(ExecutionContextInterface $context): void
    {
        $this->validateHlcs($context);

        $kind = OperationKind::tryFrom($this->kind);
        if (null === $kind) {
            if ('' !== $this->kind) {
                $context->buildViolation(\sprintf('Le genre « %s » n’est pas create, update ni delete.', $this->kind))
                    ->atPath('kind')
                    ->addViolation()
                ;
            }

            return;
        }

        $entityClass = SyncedEntityCatalog::findEntityClass($this->entityType);
        if (null === $entityClass) {
            if ('' !== $this->entityType) {
                $context->buildViolation(\sprintf('Le type d’entité « %s » n’est pas synchronisé.', $this->entityType))
                    ->atPath('entityType')
                    ->addViolation()
                ;
            }

            return;
        }

        match ($kind) {
            OperationKind::CREATE => $this->validateCreation($context, $entityClass),
            OperationKind::UPDATE => $this->validateUpdate($context, $entityClass),
            OperationKind::DELETE => $this->validateDeletion($context),
        };
    }

    private function validateHlcs(ExecutionContextInterface $context): void
    {
        if ('' !== $this->hlc) {
            try {
                $hlc = Hlc::fromString($this->hlc);
                // L’appareil signe chaque HLC qu’il produit : un autre
                // identifiant trahit une opération mal construite.
                if ($hlc->getDeviceId() !== $this->deviceId) {
                    $context->buildViolation(\sprintf('Le HLC « %s » n’a pas été produit par l’appareil « %s ».', $this->hlc, $this->deviceId))
                        ->atPath('hlc')
                        ->addViolation()
                    ;
                }
            } catch (InvalidHlcException $invalidHlcException) {
                $context->buildViolation($invalidHlcException->getMessage())
                    ->atPath('hlc')
                    ->addViolation()
                ;
            }
        }

        if (null !== $this->previousHlc) {
            try {
                Hlc::fromString($this->previousHlc);
            } catch (InvalidHlcException $invalidHlcException) {
                $context->buildViolation($invalidHlcException->getMessage())
                    ->atPath('previousHlc')
                    ->addViolation()
                ;
            }
        }
    }

    /**
     * @param class-string<SyncedEntityInterface> $entityClass
     */
    private function validateCreation(ExecutionContextInterface $context, string $entityClass): void
    {
        $this->expectNoField($context);
        // Une création porte l’objet complet : un objet JSON, jamais une
        // liste ni une valeur seule.
        if (!\is_array($this->value) || [] === $this->value || \array_is_list($this->value)) {
            $context->buildViolation('Une création porte l’entité complète dans value.')
                ->atPath('value')
                ->addViolation()
            ;
        } else {
            $this->validateValue($context, new Collection(
                fields: $entityClass::getValueConstraints(),
                extraFieldsMessage: \sprintf('La clé {{ field }} n’existe pas dans la création de %s.', $this->entityType),
                missingFieldsMessage: \sprintf('La clé {{ field }} manque dans la création de %s.', $this->entityType),
            ));
        }
        if (null !== $this->previousHlc) {
            $context->buildViolation('Une création ne remplace aucune valeur : previousHlc doit être vide.')
                ->atPath('previousHlc')
                ->addViolation()
            ;
        }
    }

    /**
     * @param class-string<SyncedEntityInterface> $entityClass
     */
    private function validateUpdate(ExecutionContextInterface $context, string $entityClass): void
    {
        if (null === $this->field) {
            $context->buildViolation('Une modification nomme le champ modifié.')
                ->atPath('field')
                ->addViolation()
            ;
        } elseif (!SyncedEntityCatalog::isSyncedField($this->entityType, $this->field)) {
            $context->buildViolation(\sprintf('Le champ « %s » de %s n’est pas synchronisé.', $this->field, $this->entityType))
                ->atPath('field')
                ->addViolation()
            ;
        } else {
            $this->validateValue($context, $entityClass::getValueConstraints()[$this->field]);
        }
        $this->expectPreviousHlc($context, 'Une modification porte le HLC de la valeur qu’elle remplace.');
    }

    private function validateDeletion(ExecutionContextInterface $context): void
    {
        $this->expectNoField($context);
        if (null !== $this->value) {
            $context->buildViolation('Une suppression ne porte aucune valeur.')
                ->atPath('value')
                ->addViolation()
            ;
        }
        $this->expectPreviousHlc($context, 'Une suppression porte le plus récent HLC de l’entité connu de son auteur.');
    }

    private function validateValue(ExecutionContextInterface $context, Constraint $valueConstraint): void
    {
        $context->getValidator()
            ->inContext($context)
            ->atPath('value')
            ->validate($this->value, $valueConstraint)
        ;
    }

    private function expectNoField(ExecutionContextInterface $context): void
    {
        if (null !== $this->field) {
            $context->buildViolation('Seule une modification nomme un champ : field doit être vide.')
                ->atPath('field')
                ->addViolation()
            ;
        }
    }

    private function expectPreviousHlc(ExecutionContextInterface $context, string $message): void
    {
        if (null === $this->previousHlc) {
            $context->buildViolation($message)
                ->atPath('previousHlc')
                ->addViolation()
            ;
        }
    }
}
