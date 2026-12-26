<?php

declare(strict_types=1);

namespace App\Validator\Sync;

use App\Domain\Sync\Command\RecordOperationBatchCommand;
use App\Domain\Sync\DTO\OperationBatchInput;
use App\Repository\Sync\OperationRepository;
use Symfony\Component\Validator\Constraint;
use Symfony\Component\Validator\ConstraintValidator;
use Symfony\Component\Validator\Exception\UnexpectedTypeException;
use Symfony\Component\Validator\Exception\UnexpectedValueException;

/**
 * Compare chaque opération à celles du journal, puis aux précédentes du
 * lot. La même opération, renvoyée après une coupure, garde son HLC : seul
 * un autre id est refusé.
 */
class UniqueOperationHlcValidator extends ConstraintValidator
{
    public function __construct(
        private readonly OperationRepository $operationRepository,
    ) {
    }

    public function validate(mixed $value, Constraint $constraint): void
    {
        if (!$constraint instanceof UniqueOperationHlc) {
            throw new UnexpectedTypeException($constraint, UniqueOperationHlc::class);
        }
        if (!$value instanceof OperationBatchInput && !$value instanceof RecordOperationBatchCommand) {
            throw new UnexpectedValueException($value, OperationBatchInput::class);
        }

        $hlcs = [];
        foreach ($value->operations as $operation) {
            $hlcs[] = $operation->hlc;
        }

        $operationIdsByHlc = $this->operationRepository->findIdsByHlcs($hlcs);
        foreach ($value->operations as $operationIndex => $operation) {
            // Un HLC vide est signalé par OperationInput.
            if ('' === $operation->hlc) {
                continue;
            }

            $operationIdsByHlc[$operation->hlc] ??= $operation->id;
            if ($operationIdsByHlc[$operation->hlc] === $operation->id) {
                continue;
            }

            $this->context->buildViolation($constraint->message)
                ->setParameter('{{ hlc }}', $operation->hlc)
                ->setParameter('{{ operation }}', $operationIdsByHlc[$operation->hlc])
                ->atPath(\sprintf('operations[%d].hlc', $operationIndex))
                ->addViolation()
            ;
        }
    }
}
