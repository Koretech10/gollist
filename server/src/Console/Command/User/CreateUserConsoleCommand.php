<?php

declare(strict_types=1);

namespace App\Console\Command\User;

use App\Domain\User\Command\CreateUserCommand;
use App\Domain\User\Enum\UserRole;
use Symfony\Component\Console\Attribute\Argument;
use Symfony\Component\Console\Attribute\AsCommand;
use Symfony\Component\Console\Attribute\Ask;
use Symfony\Component\Console\Command\Command;
use Symfony\Component\Console\Exception\InvalidArgumentException;
use Symfony\Component\Console\Helper\QuestionHelper;
use Symfony\Component\Console\Input\InputInterface;
use Symfony\Component\Console\Output\OutputInterface;
use Symfony\Component\Console\Question\Question;
use Symfony\Component\Console\Style\SymfonyStyle;
use Symfony\Component\DependencyInjection\Attribute\Target;
use Symfony\Component\Messenger\MessageBusInterface;
use Symfony\Component\Validator\Constraints\NotBlank;

/**
 * Crée l’administrateur de l’instance. Les comptes des autres utilisateurs
 * se créent depuis l’application (lot 6).
 */
#[AsCommand(name: 'app:user:create', description: 'Crée un compte administrateur')]
readonly class CreateUserConsoleCommand
{
    public function __construct(
        #[Target('command.bus')]
        private MessageBusInterface $commandBus,
    ) {
    }

    public function __invoke(
        InputInterface $input,
        OutputInterface $output,
        SymfonyStyle $io,
        #[Argument('Identifiant de connexion')]
        #[Ask('Identifiant de connexion')]
        string $username,
        #[Argument('Nom affiché (ses initiales marquent les articles cochés)')]
        #[Ask('Nom affiché')]
        string $name,
    ): int {
        // Le mot de passe n’est jamais un argument : il resterait dans
        // l’historique du shell.
        $questionHelper = new QuestionHelper();

        $passwordQuestion = $this->createHiddenQuestion('Mot de passe : ');
        $passwordQuestion->setConstraints([new NotBlank(message: 'Le mot de passe ne peut pas être vide.')]);
        $plainPassword = $questionHelper->ask($input, $output, $passwordQuestion);

        $confirmationQuestion = $this->createHiddenQuestion('Mot de passe (confirmation) : ');
        $confirmationQuestion->setValidator(static fn (mixed $confirmedPassword): mixed => $confirmedPassword === $plainPassword
            ? $confirmedPassword
            : throw new InvalidArgumentException('Les deux mots de passe saisis sont différents.'));
        $questionHelper->ask($input, $output, $confirmationQuestion);

        $this->commandBus->dispatch(new CreateUserCommand(
            username: $username,
            name: $name,
            plainPassword: \is_string($plainPassword) ? $plainPassword : '',
            role: UserRole::ROLE_ADMIN,
        ));

        $io->success(\sprintf('Compte administrateur « %s » créé.', $username));

        return Command::SUCCESS;
    }

    /**
     * Question dont la réponse n’est jamais affichée : faute de pouvoir la
     * masquer, la console échoue plutôt que d’afficher le mot de passe.
     */
    private function createHiddenQuestion(string $questionText): Question
    {
        $hiddenQuestion = new Question($questionText);
        $hiddenQuestion->setHidden(true);
        $hiddenQuestion->setHiddenFallback(false);
        // Une réponse vide arrive à null : elle devient une chaîne vide.
        $hiddenQuestion->setNormalizer(static fn (mixed $answer): mixed => $answer ?? '');

        return $hiddenQuestion;
    }
}
