<?php

declare(strict_types=1);

namespace App\Validator\Sync;

use App\Domain\User\Entity\User;
use Symfony\Bundle\SecurityBundle\Security;
use Symfony\Component\Validator\Constraint;
use Symfony\Component\Validator\ConstraintValidator;
use Symfony\Component\Validator\Exception\UnexpectedTypeException;

class AuthoredByCurrentUserValidator extends ConstraintValidator
{
    public function __construct(
        private readonly Security $security,
    ) {
    }

    public function validate(mixed $value, Constraint $constraint): void
    {
        if (!$constraint instanceof AuthoredByCurrentUser) {
            throw new UnexpectedTypeException($constraint, AuthoredByCurrentUser::class);
        }
        if (!\is_string($value) || '' === $value) {
            return;
        }

        $currentUser = $this->security->getUser();
        if ($currentUser instanceof User && $value === $currentUser->getId()) {
            return;
        }

        $this->context->buildViolation($constraint->message)
            ->setParameter('{{ author }}', $value)
            ->addViolation()
        ;
    }
}
