<?php

declare(strict_types=1);

namespace App\Domain\Sync\Util;

use App\Domain\Sync\Enum\FieldResolution;
use App\Domain\Sync\ValueObject\Hlc;

/**
 * Résout une modification reçue d’un champ face à la valeur détenue : la
 * plus récente, au sens du HLC, gagne. Chaque champ se résout seul : deux
 * modifications de champs ou d’entités différents s’appliquent toutes les
 * deux. Le client applique la même règle (FieldResolver en Dart).
 */
readonly class FieldResolver
{
    /**
     * @param Hlc $currentHlc  horodatage de la valeur détenue
     * @param Hlc $incomingHlc horodatage de la modification reçue
     */
    public function resolve(Hlc $currentHlc, Hlc $incomingHlc): FieldResolution
    {
        // Un HLC égal est celui de la valeur détenue : la même modification,
        // reçue une deuxième fois, n’a rien à changer.
        if ($incomingHlc->compareTo($currentHlc) > 0) {
            return FieldResolution::APPLY;
        }

        return FieldResolution::KEEP_CURRENT;
    }
}
