<?php

declare(strict_types=1);

namespace App\Security;

use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Security\Core\Exception\AuthenticationException;
use Symfony\Component\Security\Core\Exception\CustomUserMessageAccountStatusException;
use Symfony\Component\Security\Core\Exception\CustomUserMessageAuthenticationException;
use Symfony\Component\Security\Http\Authentication\AuthenticationFailureHandlerInterface;
use Symfony\Component\Security\Http\EntryPoint\AuthenticationEntryPointInterface;

/**
 * Répond 401 au format d’erreur de toute l’API, application/problem+json
 * (docs/normes/server.md §8) : à la connexion et sans session valable, le
 * pare-feu répond avant qu’API Platform ne traite la requête, et en texte
 * brut par défaut.
 */
readonly class AuthenticationProblemResponder implements AuthenticationEntryPointInterface, AuthenticationFailureHandlerInterface
{
    /**
     * Requête sans jeton de session vers une route qui en exige un.
     */
    public function start(Request $request, ?AuthenticationException $authException = null): Response
    {
        return $this->createUnauthorizedResponse('Cette requête exige une session : en-tête Authorization: Bearer absent.');
    }

    /**
     * Connexion ou jeton de session refusés. Seuls nos propres refus (jeton
     * inconnu, révoqué ou expiré, compte désactivé) portent un message pour
     * le client ; les autres viennent d’identifiants incorrects.
     */
    public function onAuthenticationFailure(Request $request, AuthenticationException $exception): Response
    {
        $isMessageForTheClient = $exception instanceof CustomUserMessageAuthenticationException
            || $exception instanceof CustomUserMessageAccountStatusException;

        return $this->createUnauthorizedResponse(
            $isMessageForTheClient ? $exception->getMessageKey() : 'Identifiant ou mot de passe incorrect.',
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
