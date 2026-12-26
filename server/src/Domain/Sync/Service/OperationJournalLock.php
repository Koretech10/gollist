<?php

declare(strict_types=1);

namespace App\Domain\Sync\Service;

use Doctrine\DBAL\Connection;

/**
 * Verrou PostgreSQL du journal des opérations : un lot à la fois l’écrit,
 * et une lecture qui doit voir un état cohérent attend la fin du lot en
 * cours. Verrou de transaction (xact) : PostgreSQL le libère de lui-même au
 * commit ou à l’annulation, sans appel à pg_advisory_unlock. L’appelant a
 * donc ouvert une transaction.
 */
readonly class OperationJournalLock
{
    /** Clé du verrou, propre à cet usage. */
    private const int LOCK_KEY = 20261223;

    public function __construct(
        private Connection $connection,
    ) {
    }

    public function acquireForWriting(): void
    {
        $this->connection->executeStatement('SELECT pg_advisory_xact_lock(:lockKey)', ['lockKey' => self::LOCK_KEY]);
    }

    /**
     * Partagé : deux lectures ne s’attendent pas l’une l’autre.
     */
    public function acquireForReading(): void
    {
        $this->connection->executeStatement('SELECT pg_advisory_xact_lock_shared(:lockKey)', ['lockKey' => self::LOCK_KEY]);
    }
}
