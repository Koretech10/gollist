<?php

declare(strict_types=1);

namespace App\Tests\Migrations;

use Doctrine\ORM\EntityManagerInterface;
use Doctrine\ORM\Tools\SchemaValidator;
use Symfony\Bundle\FrameworkBundle\Test\KernelTestCase;

/**
 * La base de test est créée par les migrations (make server-check) : elle
 * doit correspondre exactement au mapping des entités, sans quoi une
 * migration oubliée ou mal relue passerait inaperçue.
 */
class DatabaseSchemaTest extends KernelTestCase
{
    private const string MIGRATIONS_TABLE_DROP = 'DROP TABLE doctrine_migration_versions';

    public function testMapsTheEntitiesWithoutError(): void
    {
        self::assertSame([], $this->createSchemaValidator()->validateMapping());
    }

    public function testMigratesTheDatabaseToTheMappedSchema(): void
    {
        $schemaUpdates = \array_filter(
            $this->createSchemaValidator()->getUpdateSchemaList(),
            // La table des migrations jouées n’est pas une entité : le
            // mapping l’ignore, et le comparateur propose de la supprimer.
            static fn (string $schemaUpdate): bool => self::MIGRATIONS_TABLE_DROP !== $schemaUpdate,
        );

        self::assertSame([], \array_values($schemaUpdates));
    }

    private function createSchemaValidator(): SchemaValidator
    {
        return new SchemaValidator(self::getContainer()->get(EntityManagerInterface::class));
    }
}
