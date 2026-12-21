<?php

declare(strict_types=1);

namespace App\Tests\Console\Command\User;

use App\Domain\User\Entity\User;
use App\Domain\User\Enum\UserRole;
use App\Repository\User\UserRepository;
use PHPUnit\Framework\Attributes\DataProvider;
use Symfony\Bundle\FrameworkBundle\Console\Application;
use Symfony\Bundle\FrameworkBundle\Test\KernelTestCase;
use Symfony\Component\Console\Command\Command;
use Symfony\Component\Console\Tester\CommandTester;
use Symfony\Component\Messenger\Exception\ValidationFailedException;
use Symfony\Component\PasswordHasher\Hasher\PasswordHasherFactoryInterface;

class CreateUserConsoleCommandTest extends KernelTestCase
{
    private CommandTester $commandTester;

    protected function setUp(): void
    {
        $application = new Application(self::bootKernel());
        $this->commandTester = new CommandTester($application->find('app:user:create'));
    }

    public function testCreatesAnActiveAdministratorWithAHashedPassword(): void
    {
        $this->commandTester->setInputs(['secret-password', 'secret-password']);

        $exitCode = $this->commandTester->execute(['username' => 'alice', 'name' => 'Alice Martin']);

        self::assertSame(Command::SUCCESS, $exitCode);
        $createdUser = $this->findUserByUsername('alice');
        self::assertInstanceOf(User::class, $createdUser);
        self::assertSame('Alice Martin', $createdUser->getName());
        self::assertSame(UserRole::ROLE_ADMIN, $createdUser->getRole());
        self::assertTrue($createdUser->isActive());
        self::assertMatchesRegularExpression('/^[0-9A-HJKMNP-TV-Z]{26}$/', $createdUser->getId());
        self::assertNotSame('secret-password', $createdUser->getPasswordHash());
        self::assertTrue($this->getPasswordHasherFactory()->getPasswordHasher(User::class)->verify(
            $createdUser->getPasswordHash(),
            'secret-password',
        ));
    }

    public function testAsksForTheUsernameAndTheNameWhenTheyAreMissing(): void
    {
        $this->commandTester->setInputs(['alice', 'Alice Martin', 'secret-password', 'secret-password']);

        $exitCode = $this->commandTester->execute([]);

        self::assertSame(Command::SUCCESS, $exitCode);
        self::assertSame('Alice Martin', $this->findUserByUsername('alice')?->getName());
    }

    public function testAsksAgainForAConfirmationThatDiffers(): void
    {
        $this->commandTester->setInputs(['secret-password', 'other-password', 'secret-password']);

        $exitCode = $this->commandTester->execute(['username' => 'alice', 'name' => 'Alice Martin']);

        self::assertSame(Command::SUCCESS, $exitCode);
        self::assertStringContainsString('différents', $this->commandTester->getDisplay());
    }

    public function testAsksAgainForABlankPassword(): void
    {
        $this->commandTester->setInputs(['', 'secret-password', 'secret-password']);

        $exitCode = $this->commandTester->execute(['username' => 'alice', 'name' => 'Alice Martin']);

        self::assertSame(Command::SUCCESS, $exitCode);
        self::assertStringContainsString('Le mot de passe ne peut pas être vide.', $this->commandTester->getDisplay());
    }

    public function testRejectsAUsernameAlreadyUsed(): void
    {
        $this->commandTester->setInputs(['first-password', 'first-password']);
        $this->commandTester->execute(['username' => 'alice', 'name' => 'Alice Martin']);
        $this->commandTester->setInputs(['second-password', 'second-password']);

        $violationMessages = $this->getViolationMessages(['username' => 'alice', 'name' => 'Alice Dupont']);

        self::assertSame(['L’identifiant « "alice" » est déjà utilisé par un autre compte.'], $violationMessages);
        self::assertSame('Alice Martin', $this->findUserByUsername('alice')?->getName());
    }

    /**
     * @return iterable<string, array{string, string, string}>
     */
    public static function provideBlankValues(): iterable
    {
        yield 'identifiant vide' => [' ', 'Alice Martin', 'L’identifiant ne peut pas être vide.'];
        yield 'nom vide' => ['alice', ' ', 'Le nom ne peut pas être vide.'];
    }

    #[DataProvider('provideBlankValues')]
    public function testRejectsABlankValue(string $username, string $name, string $expectedViolationMessage): void
    {
        $this->commandTester->setInputs(['secret-password', 'secret-password']);

        $violationMessages = $this->getViolationMessages(['username' => $username, 'name' => $name]);

        self::assertSame([$expectedViolationMessage], $violationMessages);
        self::assertSame([], $this->getUserRepository()->findAll());
    }

    /**
     * @param array<string, string> $commandArguments
     *
     * @return list<string>
     */
    private function getViolationMessages(array $commandArguments): array
    {
        try {
            $this->commandTester->execute($commandArguments);
        } catch (ValidationFailedException $validationFailedException) {
            $violationMessages = [];
            foreach ($validationFailedException->getViolations() as $violation) {
                $violationMessages[] = (string) $violation->getMessage();
            }

            return $violationMessages;
        }

        self::fail('La commande aurait dû être refusée par la validation.');
    }

    private function findUserByUsername(string $username): ?User
    {
        return $this->getUserRepository()->findOneBy(['username' => $username]);
    }

    private function getUserRepository(): UserRepository
    {
        return self::getContainer()->get(UserRepository::class);
    }

    private function getPasswordHasherFactory(): PasswordHasherFactoryInterface
    {
        return self::getContainer()->get(PasswordHasherFactoryInterface::class);
    }
}
