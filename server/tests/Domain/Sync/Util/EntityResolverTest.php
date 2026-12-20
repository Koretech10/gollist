<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\Util;

use App\Domain\Sync\Enum\EntityResolution;
use App\Domain\Sync\Enum\EntityStatus;
use App\Domain\Sync\Enum\OperationKind;
use App\Domain\Sync\Util\EntityResolver;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

class EntityResolverTest extends TestCase
{
    #[DataProvider('provideOperations')]
    public function testResolvesAnOperationAgainstItsEntity(
        OperationKind $operationKind,
        EntityStatus $entityStatus,
        EntityResolution $expectedResolution,
    ): void {
        $entityResolver = new EntityResolver();

        $resolution = $entityResolver->resolve($operationKind, $entityStatus);

        self::assertSame($expectedResolution, $resolution);
    }

    /**
     * @return iterable<string, array{OperationKind, EntityStatus, EntityResolution}>
     */
    public static function provideOperations(): iterable
    {
        yield 'création d’une entité inconnue' => [OperationKind::CREATE, EntityStatus::ABSENT, EntityResolution::APPLY];
        yield 'création d’une entité existante' => [OperationKind::CREATE, EntityStatus::ALIVE, EntityResolution::KEEP_CURRENT];
        yield 'création d’une entité supprimée' => [OperationKind::CREATE, EntityStatus::DELETED, EntityResolution::KEEP_CURRENT];
        yield 'modification d’une entité inconnue' => [OperationKind::UPDATE, EntityStatus::ABSENT, EntityResolution::KEEP_CURRENT];
        yield 'modification d’une entité existante' => [OperationKind::UPDATE, EntityStatus::ALIVE, EntityResolution::APPLY];
        yield 'modification d’une entité supprimée' => [OperationKind::UPDATE, EntityStatus::DELETED, EntityResolution::KEEP_CURRENT];
        yield 'suppression d’une entité inconnue' => [OperationKind::DELETE, EntityStatus::ABSENT, EntityResolution::KEEP_CURRENT];
        yield 'suppression d’une entité existante' => [OperationKind::DELETE, EntityStatus::ALIVE, EntityResolution::APPLY];
        yield 'suppression d’une entité supprimée' => [OperationKind::DELETE, EntityStatus::DELETED, EntityResolution::KEEP_CURRENT];
    }
}
