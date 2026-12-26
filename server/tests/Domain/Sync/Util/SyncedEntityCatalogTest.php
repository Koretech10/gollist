<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\Util;

use App\Doctrine\Type\HlcType;
use App\Domain\ShoppingList\Entity\Item;
use App\Domain\Sync\Util\SyncedEntityCatalog;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Test\KernelTestCase;

class SyncedEntityCatalogTest extends KernelTestCase
{
    public function testFindsAnEntityClassByItsType(): void
    {
        self::assertSame(Item::class, SyncedEntityCatalog::findEntityClass('Item'));
        self::assertNull(SyncedEntityCatalog::findEntityClass('User'));
    }

    public function testAcceptsOnlyTheWhitelistedFields(): void
    {
        self::assertTrue(SyncedEntityCatalog::isSyncedField('Item', 'isChecked'));
        self::assertFalse(SyncedEntityCatalog::isSyncedField('Item', 'checkedBy'));
        self::assertFalse(SyncedEntityCatalog::isSyncedField('User', 'name'));
    }

    public function testGivesEachWhitelistedFieldItsHlcColumn(): void
    {
        // CLAUDE.md §7 : la liste blanche et les colonnes <champ>_hlc vont
        // toujours ensemble.
        $entityManager = self::getContainer()->get(EntityManagerInterface::class);

        foreach (SyncedEntityCatalog::ENTITY_CLASSES as $entityClass) {
            $classMetadata = $entityManager->getClassMetadata($entityClass);
            foreach ($entityClass::getSyncedFields() as $syncedField) {
                $hlcField = \sprintf('%sHlc', $syncedField);
                self::assertTrue($classMetadata->hasField($hlcField), \sprintf('%s::%s n’a pas de colonne HLC.', $entityClass, $syncedField));
                self::assertSame(HlcType::NAME, $classMetadata->getTypeOfField($hlcField));
            }
        }
    }

    public function testGivesEachWhitelistedFieldItsValueConstraint(): void
    {
        foreach (SyncedEntityCatalog::ENTITY_CLASSES as $entityClass) {
            foreach ($entityClass::getSyncedFields() as $syncedField) {
                self::assertArrayHasKey($syncedField, $entityClass::getValueConstraints(), \sprintf('%s::%s n’a pas de contrainte.', $entityClass, $syncedField));
            }
        }
    }
}
