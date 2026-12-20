<?php

declare(strict_types=1);

namespace App\Console\Command\User;

use App\Domain\User\Command\CreateUserCommand;
use App\Domain\User\Enum\UserRole;
use App\Domain\User\Exception\UsernameAlreadyUsedException;
use Symfony\Component\Console\Attribute\AsCommand;
use Symfony\Component\Console\Command\Command;
use Symfony\Component\Console\Input\InputArgument;
use Symfony\Component\Console\Input\InputInterface;
use Symfony\Component\Console\Input\InputOption;
use Symfony\Component\Console\Output\OutputInterface;
use Symfony\Component\Console\Style\SymfonyStyle;
use Symfony\Component\Messenger\Exception\HandlerFailedException;
use Symfony\Component\Messenger\MessageBusInterface;

#[AsCommand(name: 'app:user:create', description: 'Crée un compte, administrateur avec --admin')]
class CreateUserConsoleCommand extends Command
{
    public function __construct(
        private readonly MessageBusInterface $commandBus,
    ) {
        parent::__construct();
    }

    protected function configure(): void
    {
        $this
            ->addArgument('username', InputArgument::REQUIRED, 'Identifiant de connexion')
            ->addArgument('name', InputArgument::REQUIRED, 'Nom affiché (ses initiales marquent les articles cochés)')
            ->addOption('admin', null, InputOption::VALUE_NONE, 'Donne au compte le rôle d’administrateur')
            ->setHelp(<<<'HELP'
                Le mot de passe est demandé sans être affiché, deux fois : il n’est
                jamais passé en argument, pour ne pas rester dans l’historique du shell.

                    <info>bin/console app:user:create --admin alice "Alice Martin"</info>
                HELP)
        ;
    }

    protected function execute(InputInterface $input, OutputInterface $output): int
    {
        $io = new SymfonyStyle($input, $output);

        $username = $this->readRequiredText($input->getArgument('username'));
        $name = $this->readRequiredText($input->getArgument('name'));
        if ('' === $username || '' === $name) {
            $io->error('L’identifiant et le nom ne peuvent pas être vides.');

            return Command::INVALID;
        }

        $plainPassword = $this->askPassword($io);
        if (null === $plainPassword) {
            $io->error('Les deux mots de passe saisis sont différents.');

            return Command::INVALID;
        }

        $role = true === $input->getOption('admin') ? UserRole::ROLE_ADMIN : UserRole::ROLE_USER;

        try {
            $this->commandBus->dispatch(new CreateUserCommand(
                username: $username,
                name: $name,
                plainPassword: $plainPassword,
                role: $role,
            ));
        } catch (HandlerFailedException $handlerFailedException) {
            $usernameAlreadyUsedExceptions = $handlerFailedException->getWrappedExceptions(UsernameAlreadyUsedException::class);
            if ([] === $usernameAlreadyUsedExceptions) {
                throw $handlerFailedException;
            }
            $io->error(\array_values($usernameAlreadyUsedExceptions)[0]->getMessage());

            return Command::FAILURE;
        }

        $io->success(\sprintf(
            'Compte « %s » créé%s.',
            $username,
            UserRole::ROLE_ADMIN === $role ? ', avec le rôle d’administrateur' : '',
        ));

        return Command::SUCCESS;
    }

    private function readRequiredText(mixed $argumentValue): string
    {
        return \is_string($argumentValue) ? \trim($argumentValue) : '';
    }

    /**
     * Demande le mot de passe deux fois ; null si les deux saisies diffèrent.
     */
    private function askPassword(SymfonyStyle $io): ?string
    {
        $validateNotBlank = static function (mixed $answer): string {
            if (!\is_string($answer) || '' === $answer) {
                throw new \RuntimeException('Le mot de passe ne peut pas être vide.');
            }

            return $answer;
        };

        $plainPassword = $io->askHidden('Mot de passe', $validateNotBlank);
        $confirmedPassword = $io->askHidden('Mot de passe (confirmation)', $validateNotBlank);

        if (!\is_string($plainPassword) || $plainPassword !== $confirmedPassword) {
            return null;
        }

        return $plainPassword;
    }
}
