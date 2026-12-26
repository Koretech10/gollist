<?php

declare(strict_types=1);

namespace App\Domain\Sync\DTO;

use ApiPlatform\Metadata\ApiProperty;
use App\Validator\ShoppingList\ItemCategoryInSameList;
use App\Validator\Sync\UniqueOperationHlc;
use Symfony\Component\TypeInfo\Type\BuiltinType;
use Symfony\Component\TypeInfo\Type\CollectionType;
use Symfony\Component\TypeInfo\Type\GenericType;
use Symfony\Component\TypeInfo\Type\ObjectType;
use Symfony\Component\TypeInfo\TypeIdentifier;
use Symfony\Component\Validator\Constraints\Count;
use Symfony\Component\Validator\Constraints\Valid;

/**
 * Lot d’opérations envoyé par un appareil (POST /api/operations) : sa file
 * d’envoi, ou la partie qu’il en envoie.
 */
#[ItemCategoryInSameList]
#[UniqueOperationHlc]
readonly class OperationBatchInput
{
    /**
     * @param list<OperationInput> $operations
     */
    public function __construct(
        // Le type des éléments est déclaré pour API Platform, qui ne lit
        // pas la PHPDoc : sans lui, chaque opération resterait un tableau.
        // C’est l’écriture longue de list<OperationInput>.
        #[ApiProperty(nativeType: new CollectionType(
            new GenericType(
                new BuiltinType(TypeIdentifier::ARRAY),
                new BuiltinType(TypeIdentifier::INT),
                new ObjectType(OperationInput::class),
            ),
            isList: true,
        ))]
        #[Count(min: 1, minMessage: 'Un lot contient au moins une opération.')]
        #[Valid]
        public array $operations = [],
    ) {
    }
}
