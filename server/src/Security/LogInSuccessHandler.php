<?php

declare(strict_types=1);

namespace App\Security;

use App\Domain\User\Command\CreateAccessTokenCommand;
use App\Domain\User\Entity\User;
use Symfony\Component\DependencyInjection\Attribute\Target;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\Messenger\MessageBusInterface;
use Symfony\Component\Security\Core\Authentication\Token\TokenInterface;
use Symfony\Component\Security\Http\Authentication\AuthenticationSuccessHandlerInterface;

/**
 * Connexion réussie (POST /api/login, authentificateur json_login) : ouvre
 * une session et renvoie son jeton, que l’appareil envoie ensuite dans
 * l’en-tête `Authorization: Bearer` (CLAUDE.md §7), avec l’utilisateur
 * connecté : l’appareil doit nommer l’auteur de ses opérations, même hors
 * ligne.
 */
readonly class LogInSuccessHandler implements AuthenticationSuccessHandlerInterface
{
    /**
     * 32 octets aléatoires, transmis en hexadécimal (64 caractères).
     */
    private const int TOKEN_BYTES = 32;

    public function __construct(
        #[Target('command.bus')]
        private MessageBusInterface $commandBus,
    ) {
    }

    public function onAuthenticationSuccess(Request $request, TokenInterface $token): JsonResponse
    {
        $user = $token->getUser();
        \assert($user instanceof User);

        $plainToken = \bin2hex(\random_bytes(self::TOKEN_BYTES));
        $this->commandBus->dispatch(new CreateAccessTokenCommand(
            userId: $user->getId(),
            plainToken: $plainToken,
        ));

        return new JsonResponse([
            'token' => $plainToken,
            'user' => [
                'id' => $user->getId(),
                'name' => $user->getName(),
            ],
        ]);
    }
}
