<?php

declare(strict_types=1);

namespace App\Validator\Sync;

use Symfony\Component\Validator\Constraint;

/**
 * Refuse un HLC trop en avance sur l’horloge du serveur : une horloge
 * déréglée ferait sinon gagner ses modifications contre toutes les autres,
 * et HlcFactory::receive() porterait tous les appareils jusqu’à la borne du
 * format (HlcOverflowException).
 */
#[\Attribute(\Attribute::TARGET_PROPERTY)]
class HlcNotTooFarAhead extends Constraint
{
    /** Tolère un appareil mal réglé de quelques minutes. */
    public const int MAX_ADVANCE_MINUTES = 5;

    public string $message = 'Le HLC « {{ hlc }} » est en avance de plus de {{ minutes }} minutes sur l’horloge du serveur.';
}
