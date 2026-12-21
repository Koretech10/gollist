<?php

declare(strict_types=1);

namespace App\Security;

use App\Domain\User\Command\RevokeAccessTokenCommand;
use Symfony\Component\DependencyInjection\Attribute\Target;
use Symfony\Component\EventDispatcher\Attribute\AsEventListener;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Messenger\MessageBusInterface;
use Symfony\Component\Security\Http\AccessToken\HeaderAccessTokenExtractor;
use Symfony\Component\Security\Http\Event\LogoutEvent;

/**
 * Déconnexion (POST /api/logout, option logout du pare-feu) : révoque le
 * jeton de session de la requête. Les autres sessions du compte restent
 * ouvertes.
 *
 * Priorité au-dessus de celle de DefaultLogoutListener (64), qui sinon
 * répondrait par une redirection.
 */
#[AsEventListener(event: LogoutEvent::class, priority: 128, dispatcher: 'security.event_dispatcher.main')]
readonly class LogOutListener
{
    public function __construct(
        #[Target('command.bus')]
        private MessageBusInterface $commandBus,
        private AuthenticationProblemResponder $authenticationProblemResponder,
    ) {
    }

    public function __invoke(LogoutEvent $event): void
    {
        $request = $event->getRequest();
        $plainToken = new HeaderAccessTokenExtractor()->extractAccessToken($request);

        // Le pare-feu traite la déconnexion avant access_control : une
        // requête sans session valable est refusée ici.
        if (null === $event->getToken() || null === $plainToken) {
            $event->setResponse($this->authenticationProblemResponder->start($request));

            return;
        }

        $this->commandBus->dispatch(new RevokeAccessTokenCommand(plainToken: $plainToken));
        $event->setResponse(new Response(status: Response::HTTP_NO_CONTENT));
    }
}
