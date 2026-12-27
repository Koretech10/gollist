<?php

declare(strict_types=1);

namespace App\EventListener\Sync;

use App\Domain\Sync\Util\ProtocolVersion;
use Symfony\Component\EventDispatcher\Attribute\AsEventListener;
use Symfony\Component\HttpKernel\Event\RequestEvent;
use Symfony\Component\HttpKernel\Exception\BadRequestHttpException;
use Symfony\Component\HttpKernel\Exception\HttpException;

/**
 * Refuse toute synchronisation à une application plus ancienne que le
 * serveur (CLAUDE.md §7), avant de lire sa requête : rien de ce qu’elle
 * envoie n’est enregistré, et ses modifications restent dans sa file.
 *
 * Passe après le pare-feu (priorité 8) : une session refusée reste un 401.
 */
#[AsEventListener(priority: 4)]
readonly class ProtocolVersionListener
{
    private const string SYNC_ROUTE_PREFIX = 'api.sync.';

    public function __invoke(RequestEvent $event): void
    {
        $request = $event->getRequest();
        $routeName = $request->attributes->get('_route');
        if (!$event->isMainRequest() || !\is_string($routeName) || !\str_starts_with($routeName, self::SYNC_ROUTE_PREFIX)) {
            return;
        }

        $announcedVersion = $request->headers->get(ProtocolVersion::HEADER);
        $applicationVersion = ProtocolVersion::WHEN_NOT_ANNOUNCED;
        if (null !== $announcedVersion) {
            if (1 !== \preg_match('/^\d{1,9}$/D', $announcedVersion)) {
                throw new BadRequestHttpException(\sprintf('L’en-tête %s attend un nombre entier.', ProtocolVersion::HEADER));
            }
            $applicationVersion = (int) $announcedVersion;
        }

        if ($applicationVersion < ProtocolVersion::CURRENT) {
            throw new HttpException(426, \sprintf('L’application parle la version %d du protocole, le serveur la version %d : elle doit être mise à jour.', $applicationVersion, ProtocolVersion::CURRENT));
        }
    }
}
