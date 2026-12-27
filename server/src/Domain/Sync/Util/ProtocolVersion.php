<?php

declare(strict_types=1);

namespace App\Domain\Sync\Util;

/**
 * Version du protocole de synchronisation : le format des opérations, des
 * réponses et des messages Mercure. Elle augmente, avec ProtocolVersion côté
 * client, à chaque changement qu’une application plus ancienne ne saurait
 * pas lire ou écrire (docs/normes/commun.md §2).
 */
class ProtocolVersion
{
    public const int CURRENT = 1;

    public const string HEADER = 'Gollist-Protocol-Version';

    /** Les premières applications n’annonçaient pas leur version. */
    public const int WHEN_NOT_ANNOUNCED = 1;
}
