<?php

declare(strict_types=1);

namespace App\Tests\Domain\ShoppingList\Entity;

use App\Domain\ShoppingList\Entity\ShoppingList;
use App\Domain\Sync\ValueObject\Hlc;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Test\KernelTestCase;

class ShoppingListTest extends KernelTestCase
{
    private const string CREATED_HLC = '1734567890123-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string RENAMED_HLC = '1734567890456-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2B4';
    private const string DELETED_HLC = '1734567890789-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';

    private EntityManagerInterface $entityManager;

    protected function setUp(): void
    {
        $this->entityManager = self::getContainer()->get(EntityManagerInterface::class);
    }

    public function testKeepsTheHlcOfEachFieldAndTheDeletion(): void
    {
        $shoppingList = new ShoppingList('01JFZ9A0000000000000000001', 'Courses', 'a0', Hlc::fromString(self::CREATED_HLC));
        $shoppingList->setName('Courses du samedi', Hlc::fromString(self::RENAMED_HLC));
        $shoppingList->delete(new \DateTimeImmutable('2026-12-21 10:00:00'), Hlc::fromString(self::DELETED_HLC));
        $this->entityManager->persist($shoppingList);
        $this->entityManager->flush();
        $this->entityManager->clear();

        $storedShoppingList = $this->entityManager->find(ShoppingList::class, '01JFZ9A0000000000000000001');

        self::assertInstanceOf(ShoppingList::class, $storedShoppingList);
        self::assertSame('Courses du samedi', $storedShoppingList->getName());
        self::assertSame(self::RENAMED_HLC, (string) $storedShoppingList->getNameHlc());
        self::assertSame(self::CREATED_HLC, (string) $storedShoppingList->getIsArchivedHlc());
        self::assertSame(self::CREATED_HLC, (string) $storedShoppingList->getPositionHlc());
        self::assertSame(self::DELETED_HLC, (string) $storedShoppingList->getDeletedHlc());
        self::assertEquals(new \DateTimeImmutable('2026-12-21 10:00:00'), $storedShoppingList->getDeletedAt());
    }

    public function testSortsPositionsWithTheBinaryCollation(): void
    {
        // L’ordre binaire range les chiffres avant les majuscules, avant les
        // minuscules ; un tri linguistique rangerait « a » avant « B ». La
        // collation par défaut de la base dépend de son image : seule celle
        // de la colonne garantit l’ordre.
        $positionCollation = $this->entityManager->getConnection()->fetchOne(<<<'SQL'
            SELECT collation_name
            FROM information_schema.columns
            WHERE table_name = 'shopping_list' AND column_name = 'position'
            SQL);

        self::assertSame('C', $positionCollation);
    }
}
