<?php

declare(strict_types=1);

namespace App\Validator\Sync;

use App\Domain\Sync\Exception\InvalidHlcException;
use App\Domain\Sync\ValueObject\Hlc;
use Symfony\Component\Clock\ClockInterface;
use Symfony\Component\Validator\Constraint;
use Symfony\Component\Validator\ConstraintValidator;
use Symfony\Component\Validator\Exception\UnexpectedTypeException;

class HlcNotTooFarAheadValidator extends ConstraintValidator
{
    private const int MILLISECONDS_PER_MINUTE = 60_000;

    public function __construct(
        private readonly ClockInterface $clock,
    ) {
    }

    public function validate(mixed $value, Constraint $constraint): void
    {
        if (!$constraint instanceof HlcNotTooFarAhead) {
            throw new UnexpectedTypeException($constraint, HlcNotTooFarAhead::class);
        }
        if (!\is_string($value) || '' === $value) {
            return;
        }

        try {
            $hlc = Hlc::fromString($value);
        } catch (InvalidHlcException) {
            // Le format est signalé par les autres contraintes de l’opération.
            return;
        }

        $nowMilliseconds = (int) $this->clock->now()->format('Uv');
        $maxMilliseconds = $nowMilliseconds + HlcNotTooFarAhead::MAX_ADVANCE_MINUTES * self::MILLISECONDS_PER_MINUTE;
        if ($hlc->getMilliseconds() > $maxMilliseconds) {
            $this->context->buildViolation($constraint->message)
                ->setParameter('{{ hlc }}', $value)
                ->setParameter('{{ minutes }}', (string) HlcNotTooFarAhead::MAX_ADVANCE_MINUTES)
                ->addViolation()
            ;
        }
    }
}
