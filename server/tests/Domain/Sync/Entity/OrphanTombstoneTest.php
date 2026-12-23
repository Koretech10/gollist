<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\Entity;

use App\Domain\ShoppingList\Entity\Item;
use App\Domain\Sync\Entity\OrphanTombstone;
use App\Domain\Sync\ValueObject\Hlc;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Test\KernelTestCase;

class OrphanTombstoneTest extends KernelTestCase
{
    private const string DELETED_HLC = '1734567890456-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2B4';

    public function testKeepsTheTypeAndTheHlcOfTheDeletedEntity(): void
    {
        $entityManager = self::getContainer()->get(EntityManagerInterface::class);
        $entityManager->persist(new OrphanTombstone(
            '01JFZ9B0000000000000000001',
            Item::class,
            new \DateTimeImmutable('2026-12-21 10:00:00'),
            Hlc::fromString(self::DELETED_HLC),
        ));
        $entityManager->flush();
        $entityManager->clear();

        $storedTombstone = $entityManager->find(OrphanTombstone::class, '01JFZ9B0000000000000000001');

        self::assertInstanceOf(OrphanTombstone::class, $storedTombstone);
        self::assertSame('Item', $storedTombstone->getEntityType());
        self::assertSame(self::DELETED_HLC, (string) $storedTombstone->getDeletedHlc());
        self::assertEquals(new \DateTimeImmutable('2026-12-21 10:00:00'), $storedTombstone->getDeletedAt());
    }
}
