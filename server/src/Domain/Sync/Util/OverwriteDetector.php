<?php

declare(strict_types=1);

namespace App\Domain\Sync\Util;

use App\Domain\Sync\Enum\FieldResolution;
use App\Domain\Sync\Enum\OverwriteDetection;
use App\Domain\Sync\ValueObject\EntityDeletion;
use App\Domain\Sync\ValueObject\FieldWrite;
use App\Domain\Sync\ValueObject\Hlc;

/**
 * Détecte si une modification reçue d’un champ et la valeur détenue
 * s’écrasent l’une l’autre, et laquelle a perdu (F08). Le gagnant est
 * celui du FieldResolver, ou la suppression de l’entité, qui gagne
 * toujours (EntityResolver). Seul le serveur détecte les écrasements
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

    /**
     * Écritures détenues d’une entité qu’une suppression reçue écrase :
     * celles d’un autre auteur, plus récentes que tout ce que l’auteur de
     * la suppression connaissait de l’entité. Elles ont été faites sans
     * qu’il le sache.
     *
     * @param list<FieldWrite> $currentWrites       écritures détenues des
     *                                              champs de l’entité
     * @param Hlc              $incomingPreviousHlc plus récent HLC de
     *                                              l’entité connu de
     *                                              l’auteur de la
     *                                              suppression
     *
     * @return list<FieldWrite> les écritures écrasées, dans l’ordre reçu
     */
    public function detectWritesOverwrittenByDeletion(array $currentWrites, EntityDeletion $incomingDeletion, Hlc $incomingPreviousHlc): array
    {
        $overwrittenWrites = [];
        foreach ($currentWrites as $currentWrite) {
            if ($currentWrite->getAuthor() === $incomingDeletion->getAuthor()) {
                continue;
            }
            if ($currentWrite->getHlc()->compareTo($incomingPreviousHlc) > 0) {
                $overwrittenWrites[] = $currentWrite;
            }
        }

        return $overwrittenWrites;
    }

    /**
     * Une modification reçue d’une entité déjà supprimée est refusée. Son
     * auteur ne pouvait pas connaître la suppression, sans quoi il n’aurait
     * plus eu l’entité à modifier : les deux sont concurrentes, et la
     * suppression l’écrase, sauf si c’est la sienne.
     */
    public function isWriteOverwrittenByDeletion(FieldWrite $incomingWrite, EntityDeletion $currentDeletion): bool
    {
        return $incomingWrite->getAuthor() !== $currentDeletion->getAuthor();
    }
}
