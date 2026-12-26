<?php

declare(strict_types=1);

namespace App\Domain\Sync\ApiResource;

use ApiPlatform\Metadata\ApiResource;
use ApiPlatform\Metadata\Get;
use ApiPlatform\Metadata\QueryParameter;
use App\Domain\Sync\ApiProvider\OperationCatchUpProvider;
use App\Domain\Sync\Exception\FullResyncRequiredException;
use Symfony\Component\Validator\Constraints\NotBlank;
use Symfony\Component\Validator\Constraints\Regex;
use Symfony\Component\Validator\Constraints\Sequentially;
use Symfony\Component\Validator\Constraints\Type;

/**
 * Rattrapage d’un appareil : les opérations enregistrées depuis le dernier
 * numéro de séquence qu’il connaît, de tous les auteurs et de tous les
 * appareils, y compris celles qui sont restées sans effet. Un appareil trop
 * ancien pour le journal conservé reçoit un 410 et télécharge l’instantané.
 */
#[ApiResource(
    operations: [
        new Get(
            uriTemplate: '/operations',
            // Une clé vide (field, previousHlc…) reste présente, à null.
            normalizationContext: ['skip_null_values' => false],
            security: "is_granted('ROLE_USER')",
            exceptionToStatus: [FullResyncRequiredException::class => 410],
            name: 'api.sync.catch_up',
            provider: OperationCatchUpProvider::class,
            parameters: [
                'since' => new QueryParameter(
                    schema: ['type' => 'integer', 'minimum' => 0],
                    description: 'Dernier numéro de séquence connu de l’appareil, 0 s’il n’en connaît aucun.',
                    required: true,
                    constraints: [
                        new Sequentially([
                            new Type(['string', 'int'], message: 'Le numéro de séquence est un entier positif ou nul.'),
                            new NotBlank(message: 'Le numéro de séquence ne peut pas être vide.'),
                            // 18 chiffres tiennent toujours dans un entier de 64 bits.
                            new Regex(pattern: '/^\d{1,18}$/D', message: 'Le numéro de séquence est un entier positif ou nul.'),
                        ]),
                    ],
                ),
            ],
        ),
    ],
)]
readonly class OperationCatchUp
{
    /**
     * @param list<RecordedOperation> $operations par numéro de séquence croissant
     * @param bool                    $hasMore    vrai s’il en reste : l’appareil
     *                                            redemande depuis le dernier
     *                                            numéro reçu
     */
    public function __construct(
        public array $operations,
        public bool $hasMore,
    ) {
    }
}
