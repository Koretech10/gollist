<?php

declare(strict_types=1);

namespace App\Security;

use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Security\Core\Exception\AuthenticationException;
use Symfony\Component\Security\Core\Exception\CustomUserMessageAccountStatusException;
use Symfony\Component\Security\Http\Authentication\AuthenticationFailureHandlerInterface;

/**
 * Répond 401 au format d’erreur de toute l’API, application/problem+json
 * (docs/normes/server.md §8) : à la connexion, le pare-feu répond avant
 * qu’API Platform ne traite la requête.
 */
readonly class AuthenticationProblemResponder implements AuthenticationFailureHandlerInterface
{
    /**
     * Connexion refusée. Seul notre propre refus (compte désactivé) porte un
     * message pour le client ; les autres viennent d’identifiants incorrects.
     */
    public function onAuthenticationFailure(Request $request, AuthenticationException $exception): Response
    {
        return $this->createUnauthorizedResponse(
            $exception instanceof CustomUserMessageAccountStatusException
                ? $exception->getMessageKey()
                : 'Identifiant ou mot de passe incorrect.',
        );
    }

    private function createUnauthorizedResponse(string $detail): JsonResponse
    {
        // Mêmes champs que les erreurs produites par API Platform.
        return new JsonResponse(
            data: [
                'title' => 'An error occurred',
                'detail' => $detail,
                'status' => Response::HTTP_UNAUTHORIZED,
                'type' => \sprintf('/errors/%d', Response::HTTP_UNAUTHORIZED),
            ],
            status: Response::HTTP_UNAUTHORIZED,
            headers: [
                'Content-Type' => 'application/problem+json',
                'WWW-Authenticate' => 'Bearer',
            ],
        );
    }
}
