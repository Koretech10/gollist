<?php

declare(strict_types=1);

namespace App\Tests\Domain\ShoppingList\Entity;

use App\Domain\ShoppingList\Entity\Category;
use App\Domain\ShoppingList\Entity\Item;
use App\Domain\ShoppingList\Entity\ShoppingList;
use App\Domain\ShoppingList\Exception\CategoryOfAnotherShoppingListException;
use App\Domain\Sync\ValueObject\Hlc;
use App\Domain\User\Entity\User;
use App\Domain\User\Enum\UserRole;
use Doctrine\DBAL\Exception\ForeignKeyConstraintViolationException;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Test\KernelTestCase;

class ItemTest extends KernelTestCase
{
    private const string CREATED_HLC = '1734567890123-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string CHECKED_HLC = '1734567890456-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2B4';
    private const string MOVED_HLC = '1734567890789-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string DELETED_HLC = '1734567891000-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2B4';

    private EntityManagerInterface $entityManager;

    private User $alice;

    private User $bob;

    private ShoppingList $shoppingList;

    private Category $defaultCategory;

    protected function setUp(): void
    {
        $this->entityManager = self::getContainer()->get(EntityManagerInterface::class);
        $this->alice = new User('01JFZ9U0000000000000000001', 'alice', 'Alice', 'hash', UserRole::ROLE_USER);
        $this->bob = new User('01JFZ9U0000000000000000002', 'bob', 'Bob', 'hash', UserRole::ROLE_USER);
        $this->shoppingList = new ShoppingList('01JFZ9A0000000000000000001', 'Courses', 'a0', Hlc::fromString(self::CREATED_HLC));
        $this->defaultCategory = new Category('01JFZ9C0000000000000000001', $this->shoppingList, 'Sans catégorie', 'a0', true, Hlc::fromString(self::CREATED_HLC));
        foreach ([$this->alice, $this->bob, $this->shoppingList, $this->defaultCategory] as $existingEntity) {
            $this->entityManager->persist($existingEntity);
        }
    }

    public function testKeepsTheHlcOfEachFieldAndTheDeletion(): void
    {
        $dairyCategory = new Category('01JFZ9C0000000000000000002', $this->shoppingList, 'Frais', 'a1', false, Hlc::fromString(self::CREATED_HLC));
        $this->entityManager->persist($dairyCategory);
        $item = new Item('01JFZ9B0000000000000000001', $this->shoppingList, $this->defaultCategory, '1 L lait', 'a0', $this->alice, Hlc::fromString(self::CREATED_HLC));
        $item->check(Hlc::fromString(self::CHECKED_HLC), $this->bob, new \DateTimeImmutable('2026-12-21 10:00:00'));
        $item->setCategory($dairyCategory, Hlc::fromString(self::MOVED_HLC));
        $item->delete(new \DateTimeImmutable('2026-12-21 11:00:00'), Hlc::fromString(self::DELETED_HLC));
        $this->entityManager->persist($item);
        $this->entityManager->flush();
        $this->entityManager->clear();

        $storedItem = $this->entityManager->find(Item::class, '01JFZ9B0000000000000000001');

        self::assertInstanceOf(Item::class, $storedItem);
        self::assertSame('01JFZ9A0000000000000000001', $storedItem->getShoppingList()->getId());
        self::assertSame('01JFZ9C0000000000000000002', $storedItem->getCategory()->getId());
        self::assertSame(self::MOVED_HLC, (string) $storedItem->getCategoryHlc());
        self::assertSame(self::CREATED_HLC, (string) $storedItem->getLabelHlc());
        self::assertTrue($storedItem->isChecked());
        self::assertSame(self::CHECKED_HLC, (string) $storedItem->getIsCheckedHlc());
        self::assertSame('bob', $storedItem->getCheckedBy()?->getUsername());
        self::assertEquals(new \DateTimeImmutable('2026-12-21 10:00:00'), $storedItem->getCheckedAt());
        self::assertSame('alice', $storedItem->getUpdatedBy()->getUsername());
        self::assertSame(self::CREATED_HLC, (string) $storedItem->getPositionHlc());
        self::assertSame(self::DELETED_HLC, (string) $storedItem->getDeletedHlc());
    }

    public function testForgetsWhoCheckedAnUncheckedItem(): void
    {
        $item = new Item('01JFZ9B0000000000000000001', $this->shoppingList, $this->defaultCategory, '1 L lait', 'a0', $this->alice, Hlc::fromString(self::CREATED_HLC));
        $item->check(Hlc::fromString(self::CHECKED_HLC), $this->bob, new \DateTimeImmutable('2026-12-21 10:00:00'));
        $item->uncheck(Hlc::fromString(self::MOVED_HLC));

        self::assertFalse($item->isChecked());
        self::assertNull($item->getCheckedBy());
        self::assertNull($item->getCheckedAt());
    }

    public function testRejectsACategoryOfAnotherShoppingListAtCreation(): void
    {
        $this->expectException(CategoryOfAnotherShoppingListException::class);

        new Item('01JFZ9B0000000000000000001', $this->shoppingList, $this->createCategoryOfAnotherShoppingList(), '1 L lait', 'a0', $this->alice, Hlc::fromString(self::CREATED_HLC));
    }

    public function testRejectsAMoveToACategoryOfAnotherShoppingList(): void
    {
        $item = new Item('01JFZ9B0000000000000000001', $this->shoppingList, $this->defaultCategory, '1 L lait', 'a0', $this->alice, Hlc::fromString(self::CREATED_HLC));

        $this->expectException(CategoryOfAnotherShoppingListException::class);

        $item->setCategory($this->createCategoryOfAnotherShoppingList(), Hlc::fromString(self::MOVED_HLC));
    }

    public function testCannotBeStoredInACategoryOfAnotherShoppingList(): void
    {
        $otherCategory = $this->createCategoryOfAnotherShoppingList();
        $this->entityManager->persist($otherCategory->getShoppingList());
        $this->entityManager->persist($otherCategory);
        $this->entityManager->persist(new Item('01JFZ9B0000000000000000001', $this->shoppingList, $this->defaultCategory, '1 L lait', 'a0', $this->alice, Hlc::fromString(self::CREATED_HLC)));
        $this->entityManager->flush();

        $this->expectException(ForeignKeyConstraintViolationException::class);

        // Une écriture directe, qui contourne l’entité, est refusée par la base.
        $this->entityManager->getConnection()->executeStatement(
            'UPDATE item SET category_id = :categoryId',
            ['categoryId' => $otherCategory->getId()],
        );
    }

    public function testSortsPositionsWithTheBinaryCollation(): void
    {
        $positionCollation = $this->entityManager->getConnection()->fetchOne(<<<'SQL'
            SELECT collation_name
            FROM information_schema.columns
            WHERE table_name = 'item' AND column_name = 'position'
            SQL);

        self::assertSame('C', $positionCollation);
    }

    public function testIsPurgedWithItsShoppingList(): void
    {
        $this->entityManager->persist(new Item('01JFZ9B0000000000000000001', $this->shoppingList, $this->defaultCategory, '1 L lait', 'a0', $this->alice, Hlc::fromString(self::CREATED_HLC)));
        $this->entityManager->flush();

        $connection = $this->entityManager->getConnection();
        // Les articles et les catégories de la liste partent dans la même
        // requête : la clé de l’article vers sa catégorie ne la bloque pas.
        $connection->executeStatement('DELETE FROM shopping_list');

        self::assertSame(0, $connection->fetchOne('SELECT COUNT(*) FROM item'));
    }

    private function createCategoryOfAnotherShoppingList(): Category
    {
        $otherShoppingList = new ShoppingList('01JFZ9A0000000000000000002', 'Bricolage', 'a1', Hlc::fromString(self::CREATED_HLC));

        return new Category('01JFZ9C0000000000000000002', $otherShoppingList, 'Sans catégorie', 'a0', true, Hlc::fromString(self::CREATED_HLC));
    }
}
