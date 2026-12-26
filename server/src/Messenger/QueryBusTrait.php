<?php

declare(strict_types=1);

namespace App\Messenger;

use Symfony\Component\Messenger\Exception\HandlerFailedException;
use Symfony\Component\Messenger\Exception\LogicException;
use Symfony\Component\Messenger\MessageBusInterface;
use Symfony\Component\Messenger\Stamp\HandledStamp;

/**
 * HandleTrait de Messenger, sur le bus des queries : la classe qui l’utilise
 * reçoit query.bus dans sa propriété $queryBus, plutôt que dans $messageBus
 * (interdit, docs/normes/server.md §6).
 */
trait QueryBusTrait
{
    private readonly MessageBusInterface $queryBus;

    /**
     * Dispatche la query sur query.bus et renvoie le résultat de son unique
     * handler. L’exception de ce handler est relancée telle quelle, sans
     * l’enveloppe de Messenger : l’appelant attend celle du domaine.
     *
     * @throws \Throwable
     */
    private function query(object $query): mixed
    {
        try {
            $envelope = $this->queryBus->dispatch($query);
        } catch (HandlerFailedException $handlerFailedException) {
            throw $handlerFailedException->getPrevious() ?? $handlerFailedException;
        }
        $handledStamps = $envelope->all(HandledStamp::class);

        if (1 !== \count($handledStamps)) {
            throw new LogicException(\sprintf('La query %s doit être traitée par un seul handler, elle l’a été %d fois.', \get_debug_type($query), \count($handledStamps)));
        }

        return $handledStamps[0]->getResult();
    }
}
