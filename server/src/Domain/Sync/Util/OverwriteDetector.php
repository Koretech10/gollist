<?php

declare(strict_types=1);

namespace App\Domain\Sync\Util;

use App\Domain\Sync\Enum\FieldResolution;
use App\Domain\Sync\Enum\OverwriteDetection;
use App\Domain\Sync\ValueObject\FieldWrite;
use App\Domain\Sync\ValueObject\Hlc;

/**
 * Détecte si une modification reçue d’un champ et la valeur détenue
 * s’écrasent l’une l’autre, et laquelle a perdu (F08). Le gagnant est
 * celui du FieldResolver. Seul le serveur détecte les écrasements
 * (CLAUDE.md §7) : cette règle n’a pas d’équivalent en Dart.
 */
readonly class OverwriteDetector
{
    public function __construct(
        private FieldResolver $fieldResolver,
    ) {
    }

    /**
     * @param Hlc $incomingPreviousHlc horodatage de la valeur que remplaçait
     *                                 la modification reçue, sur l’appareil
     *                                 de son auteur
     */
    public function detect(FieldWrite $currentWrite, FieldWrite $incomingWrite, Hlc $incomingPreviousHlc): OverwriteDetection
    {
        // L’auteur de la modification reçue avait reçu la valeur détenue :
        // il la corrige après l’avoir vue, il ne l’écrase pas.
        if ($incomingPreviousHlc->equals($currentWrite->getHlc())) {
            return OverwriteDetection::NO_OVERWRITE;
        }

        // Une personne ne s’écrase pas elle-même, même depuis deux appareils.
        if ($currentWrite->getAuthor() === $incomingWrite->getAuthor()) {
            return OverwriteDetection::NO_OVERWRITE;
        }

        // F08 : deux personnes qui cochent le même article ne déclenchent rien.
        if ($currentWrite->getValue() === $incomingWrite->getValue()) {
            return OverwriteDetection::NO_OVERWRITE;
        }

        $fieldResolution = $this->fieldResolver->resolve(
            currentHlc: $currentWrite->getHlc(),
            incomingHlc: $incomingWrite->getHlc(),
        );

        return match ($fieldResolution) {
            FieldResolution::APPLY => OverwriteDetection::INCOMING_OVERWRITES_CURRENT,
            FieldResolution::KEEP_CURRENT => OverwriteDetection::CURRENT_OVERWRITES_INCOMING,
        };
    }
}
