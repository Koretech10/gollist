<?php

declare(strict_types=1);

namespace App\Domain\Sync\Enum;

/**
 * Décision de l’OverwriteDetector pour une modification reçue d’un champ
 * (incoming) face à la valeur détenue (current) : laquelle des deux écrase
 * l’autre, s’il y a écrasement. L’auteur de l’écriture écrasée doit être
 * notifié (F08).
 */
enum OverwriteDetection: string
{
    case NO_OVERWRITE = 'no_overwrite';
    case INCOMING_OVERWRITES_CURRENT = 'incoming_overwrites_current';
    case CURRENT_OVERWRITES_INCOMING = 'current_overwrites_incoming';
}
