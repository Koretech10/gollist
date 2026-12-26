<?php

declare(strict_types=1);

namespace App\Domain\Sync\Command;

use App\Domain\Sync\DTO\OperationInput;
use App\Validator\ShoppingList\ItemCategoryInSameList;
use App\Validator\Sync\UniqueOperationHlc;
use Symfony\Component\Validator\Constraints\Callback;
use Symfony\Component\Validator\Constraints\Count;
use Symfony\Component\Validator\Constraints\NotBlank;
use Symfony\Component\Validator\Constraints\Ulid;
use Symfony\Component\Validator\Constraints\Valid;
use Symfony\Component\Validator\Context\ExecutionContextInterface;

/**
 * Enregistre dans le journal un lot d’opérations reçu d’un appareil, puis
 * les applique dans l’ordre. Une opération déjà connue n’est ni enregistrée
 * ni appliquée une seconde fois.
 */
#[ItemCategoryInSameList]
#[UniqueOperationHlc]
readonly class RecordOperationBatchCommand
{
    /**
     * @param string               $authorId   le compte connecté, auteur de chaque opération
     * @param list<OperationInput> $operations
     */
    public function __construct(
        #[NotBlank(message: 'L’auteur du lot ne peut pas être vide.')]
        #[Ulid(message: 'L’auteur du lot {{ value }} n’est pas un ULID.')]
        public string $authorId,
        #[Count(min: 1, minMessage: 'Un lot contient au moins une opération.')]
        #[Valid]
        public array $operations,
    ) {
    }

    #[Callback]
    public function validateAuthors(ExecutionContextInterface $context): void
    {
        foreach ($this->operations as $operationIndex => $operationInput) {
            if ($operationInput->author !== $this->authorId) {
                $context->buildViolation(\sprintf('L’opération « %s » annonce un autre auteur que celui du lot.', $operationInput->id))
                    ->atPath(\sprintf('operations[%d].author', $operationIndex))
                    ->addViolation()
                ;
            }
        }
    }
}
