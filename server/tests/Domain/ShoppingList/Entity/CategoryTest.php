<?php

declare(strict_types=1);

namespace App\Tests\Domain\ShoppingList\Entity;

use App\Domain\ShoppingList\Entity\Category;
use App\Domain\ShoppingList\Entity\ShoppingList;
use App\Domain\Sync\ValueObject\Hlc;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Test\KernelTestCase;

class CategoryTest extends KernelTestCase
{
    private const string CREATED_HLC = '1734567890123-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string MOVED_HLC = '1734567890456-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2B4';
    private const string DELETED_HLC = '1734567890789-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';

    private EntityManagerInterface $entityManager;

    protected function setUp(): void
    {
        $this->entityManager = self::getContainer()->get(EntityManagerInterface::class);
    }

    public function testKeepsTheHlcOfEachFieldAndTheDeletion(): void
    {
        $category = new Category('01JFZ9C0000000000000000001', $this->createShoppingList(), 'Frais', 'a0', false, Hlc::fromString(self::CREATED_HLC));
        $category->setPosition('a1', Hlc::fromString(self::MOVED_HLC));
        $category->delete(new \DateTimeImmutable('2026-12-21 10:00:00'), Hlc::fromString(self::DELETED_HLC));
        $this->entityManager->persist($category);
        $this->entityManager->flush();
        $this->entityManager->clear();

        $storedCategory = $this->entityManager->find(Category::class, '01JFZ9C0000000000000000001');

        self::assertInstanceOf(Category::class, $storedCategory);
        self::assertSame('01JFZ9A0000000000000000001', $storedCategory->getShoppingList()->getId());
        self::assertSame(self::CREATED_HLC, (string) $storedCategory->getNameHlc());
        self::assertSame('a1', $storedCategory->getPosition());
        self::assertSame(self::MOVED_HLC, (string) $storedCategory->getPositionHlc());
        self::assertFalse($storedCategory->isDefault());
        self::assertSame(self::DELETED_HLC, (string) $storedCategory->getDeletedHlc());
    }

    public function testSortsPositionsWithTheBinaryCollation(): void
    {
        $positionCollation = $this->entityManager->getConnection()->fetchOne(<<<'SQL'
            SELECT collation_name
            FROM information_schema.columns
            WHERE table_name = 'category' AND column_name = 'position'
            SQL);

        self::assertSame('C', $positionCollation);
    }

    public function testIsPurgedWithItsShoppingList(): void
    {
        $this->entityManager->persist(new Category('01JFZ9C0000000000000000001', $this->createShoppingList(), 'Sans catégorie', 'a0', true, Hlc::fromString(self::CREATED_HLC)));
        $this->entityManager->flush();

        $connection = $this->entityManager->getConnection();
        $connection->executeStatement('DELETE FROM shopping_list');

        self::assertSame(0, $connection->fetchOne('SELECT COUNT(*) FROM category'));
    }

    private function createShoppingList(): ShoppingList
    {
        $shoppingList = new ShoppingList('01JFZ9A0000000000000000001', 'Courses', 'a0', Hlc::fromString(self::CREATED_HLC));
        $this->entityManager->persist($shoppingList);

        return $shoppingList;
    }
}
