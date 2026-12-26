<?php

declare(strict_types=1);

namespace App\Domain\Sync\Interface;

use App\Domain\Sync\Entity\Operation;
use App\Domain\Sync\Exception\UnknownSyncFieldException;
use Symfony\Component\DependencyInjection\Attribute\AutoconfigureTag;

/**
 * Écrit dans un type d’entité synchronisée ce que porte une opération que
 * les règles de résolution ont acceptée (OperationApplier).
 */
#[AutoconfigureTag]
interface SyncedEntityWriterInterface
{
    /**
     * @return class-string<SyncedEntityInterface>
     */
    public static function getEntityClass(): string;

    /**
     * L’entité que crée l’opération, ou null si elle se rattache à une
     * entité que le serveur ne connaît pas (jamais créée, ou purgée).
     */
    public function create(Operation $operation): ?SyncedEntityInterface;

    /**
     * Remplace la valeur du champ que modifie l’opération.
     *
     * @return bool faux si la nouvelle valeur désigne une entité que le
     *              serveur ne connaît pas : rien n’est alors écrit
     *
     * @throws UnknownSyncFieldException
     */
    public function writeField(SyncedEntityInterface $entity, Operation $operation): bool;
}
