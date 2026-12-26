<?php

declare(strict_types=1);

namespace App\Validator\ShoppingList;

use App\Domain\ShoppingList\Entity\Category;
use App\Domain\ShoppingList\Entity\Item;
use App\Domain\Sync\Command\RecordOperationBatchCommand;
use App\Domain\Sync\DTO\OperationBatchInput;
use App\Domain\Sync\DTO\OperationInput;
use App\Domain\Sync\Enum\OperationKind;
use App\Repository\ShoppingList\CategoryRepository;
use App\Repository\ShoppingList\ItemRepository;
use Symfony\Component\Validator\Constraint;
use Symfony\Component\Validator\ConstraintValidator;
use Symfony\Component\Validator\Exception\UnexpectedTypeException;
use Symfony\Component\Validator\Exception\UnexpectedValueException;

/**
 * La liste d’un article et celle d’une catégorie, fixées à leur création,
 * se lisent en base ou dans une création du même lot. Une liste ou une
 * catégorie inconnue n’est pas une erreur du lot : elle a pu être purgée
 * pendant que l’appareil était hors ligne. L’opération est alors refusée à
 * son application, sans bloquer les autres.
 */
class ItemCategoryInSameListValidator extends ConstraintValidator
{
    public function __construct(
        private readonly CategoryRepository $categoryRepository,
        private readonly ItemRepository $itemRepository,
    ) {
    }

    public function validate(mixed $value, Constraint $constraint): void
    {
        if (!$constraint instanceof ItemCategoryInSameList) {
            throw new UnexpectedTypeException($constraint, ItemCategoryInSameList::class);
        }
        if (!$value instanceof OperationBatchInput && !$value instanceof RecordOperationBatchCommand) {
            throw new UnexpectedValueException($value, OperationBatchInput::class);
        }

        // Catégorie visée par chaque opération qui range un article.
        $targetCategoryIds = [];
        $itemIds = [];
        foreach ($value->operations as $operationIndex => $operation) {
            $targetCategoryId = $this->findTargetCategoryId($operation);
            if (null !== $targetCategoryId) {
                $targetCategoryIds[$operationIndex] = $targetCategoryId;
                $itemIds[] = $operation->entityId;
            }
        }
        if ([] === $targetCategoryIds) {
            return;
        }

        // La base passe avant le lot : une création d’une entité déjà
        // connue sera refusée.
        $categoryListIds = [
            ...$this->findCreatedListIds($value->operations, Category::getEntityType()),
            ...$this->categoryRepository->findShoppingListIds(\array_values($targetCategoryIds)),
        ];
        $itemListIds = [
            ...$this->findCreatedListIds($value->operations, Item::getEntityType()),
            ...$this->itemRepository->findShoppingListIds($itemIds),
        ];

        foreach ($targetCategoryIds as $operationIndex => $targetCategoryId) {
            $itemId = $value->operations[$operationIndex]->entityId;
            $categoryListId = $categoryListIds[$targetCategoryId] ?? null;
            $itemListId = $itemListIds[$itemId] ?? null;
            if (null === $categoryListId || null === $itemListId || $categoryListId === $itemListId) {
                continue;
            }

            $this->context->buildViolation($constraint->message)
                ->setParameter('{{ category }}', $targetCategoryId)
                ->setParameter('{{ item }}', $itemId)
                ->atPath(\sprintf('operations[%d].value', $operationIndex))
                ->addViolation()
            ;
        }
    }

    private function findTargetCategoryId(OperationInput $operation): ?string
    {
        if (Item::getEntityType() !== $operation->entityType) {
            return null;
        }

        return match (OperationKind::tryFrom($operation->kind)) {
            OperationKind::CREATE => $this->findCreatedReference($operation, 'category'),
            OperationKind::UPDATE => 'category' === $operation->field && \is_string($operation->value) ? $operation->value : null,
            default => null,
        };
    }

    /**
     * Liste de chaque entité d’un type que crée le lot, par identifiant.
     *
     * @param list<OperationInput> $operations
     *
     * @return array<string, string>
     */
    private function findCreatedListIds(array $operations, string $entityType): array
    {
        $createdListIds = [];
        foreach ($operations as $operation) {
            if ($entityType !== $operation->entityType || OperationKind::CREATE->value !== $operation->kind) {
                continue;
            }
            $shoppingListId = $this->findCreatedReference($operation, 'shoppingList');
            if (null !== $shoppingListId) {
                $createdListIds[$operation->entityId] = $shoppingListId;
            }
        }

        return $createdListIds;
    }

    /**
     * Le contenu de value n’est pas encore vérifié : OperationInput signale
     * lui-même une référence mal formée.
     */
    private function findCreatedReference(OperationInput $operation, string $key): ?string
    {
        if (!\is_array($operation->value)) {
            return null;
        }
        $reference = $operation->value[$key] ?? null;

        return \is_string($reference) ? $reference : null;
    }
}
