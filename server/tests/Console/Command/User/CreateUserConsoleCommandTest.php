<?php

declare(strict_types=1);

namespace App\Tests\Console\Command\User;

use App\Domain\User\Entity\User;
use App\Domain\User\Enum\UserRole;
use App\Repository\User\UserRepository;
use Symfony\Bundle\FrameworkBundle\Console\Application;
use Symfony\Bundle\FrameworkBundle\Test\KernelTestCase;
use Symfony\Component\Console\Command\Command;
use Symfony\Component\Console\Tester\CommandTester;
use Symfony\Component\PasswordHasher\Hasher\PasswordHasherFactoryInterface;

class CreateUserConsoleCommandTest extends KernelTestCase
{
    private CommandTester $commandTester;

    protected function setUp(): void
    {
        $application = new Application(self::bootKernel());
        $this->commandTester = new CommandTester($application->find('app:user:create'));
    }

    public function testCreatesAnActiveUserWithAHashedPassword(): void
    {
        $this->commandTester->setInputs(['secret-password', 'secret-password']);

        $exitCode = $this->commandTester->execute(['username' => 'alice', 'name' => 'Alice Martin']);

        self::assertSame(Command::SUCCESS, $exitCode);
        $createdUser = $this->getUserRepository()->findOneByUsername('alice');
        self::assertInstanceOf(User::class, $createdUser);
        self::assertSame('Alice Martin', $createdUser->getName());
        self::assertSame(UserRole::ROLE_USER, $createdUser->getRole());
        self::assertTrue($createdUser->isActive());
        self::assertMatchesRegularExpression('/^[0-9A-HJKMNP-TV-Z]{26}$/', $createdUser->getId());
        self::assertNotSame('secret-password', $createdUser->getPasswordHash());
        self::assertTrue($this->getPasswordHasherFactory()->getPasswordHasher(User::class)->verify(
            $createdUser->getPasswordHash(),
            'secret-password',
        ));
    }

    public function testGivesTheAdminRoleWithTheAdminOption(): void
    {
        $this->commandTester->setInputs(['secret-password', 'secret-password']);

        $exitCode = $this->commandTester->execute(['username' => 'admin', 'name' => 'Admin', '--admin' => true]);

        self::assertSame(Command::SUCCESS, $exitCode);
        self::assertSame(UserRole::ROLE_ADMIN, $this->getUserRepository()->findOneByUsername('admin')?->getRole());
    }

    public function testRejectsAUsernameAlreadyUsed(): void
    {
        $this->commandTester->setInputs(['first-password', 'first-password']);
        $this->commandTester->execute(['username' => 'alice', 'name' => 'Alice Martin']);

        $this->commandTester->setInputs(['second-password', 'second-password']);
        $exitCode = $this->commandTester->execute(['username' => 'alice', 'name' => 'Alice Dupont']);

        self::assertSame(Command::FAILURE, $exitCode);
        self::assertStringContainsString('déjà utilisé', $this->commandTester->getDisplay());
        self::assertSame('Alice Martin', $this->getUserRepository()->findOneByUsername('alice')?->getName());
    }

    public function testRejectsDifferentPasswordConfirmation(): void
    {
        $this->commandTester->setInputs(['secret-password', 'other-password']);

        $exitCode = $this->commandTester->execute(['username' => 'alice', 'name' => 'Alice Martin']);

        self::assertSame(Command::INVALID, $exitCode);
        self::assertNull($this->getUserRepository()->findOneByUsername('alice'));
    }

    public function testRejectsABlankName(): void
    {
        $exitCode = $this->commandTester->execute(['username' => 'alice', 'name' => '   ']);

        self::assertSame(Command::INVALID, $exitCode);
        self::assertNull($this->getUserRepository()->findOneByUsername('alice'));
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
