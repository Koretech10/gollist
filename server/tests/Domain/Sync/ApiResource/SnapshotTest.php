<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\ApiResource;

use App\Domain\ShoppingList\Entity\Category;
use App\Domain\ShoppingList\Entity\Item;
use App\Domain\ShoppingList\Entity\ShoppingList;
use App\Domain\Sync\Entity\Operation;
use App\Domain\Sync\Entity\OrphanTombstone;
use App\Domain\Sync\Enum\OperationKind;
use App\Domain\Sync\ValueObject\Hlc;
use App\Repository\User\UserRepository;
use App\Tests\Helper\UserSessionTrait;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;

class SnapshotTest extends WebTestCase
{
    use UserSessionTrait;

    private const string DEVICE_ID = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string CREATED_HLC = '1734567890123-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string UPDATED_HLC = '1734567890456-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string DELETED_HLC = '1734567890789-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';

    private string $plainToken;

    protected function setUp(): void
    {
        $this->client = self::createClient();
        $this->createUser('alice', 'secret-password');
        $this->plainToken = $this->openSession('alice', 'secret-password');
    }

    public function testReturnsTheLiveEntitiesAndTheTombstones(): void
    {
        $aliceId = $this->createEntities();

        $this->requestSnapshot();

        self::assertResponseStatusCodeSame(200);
        self::assertSame(
            [
                'lastServerSequence' => 7,
                'shoppingLists' => [[
                    'id' => '01JFZ9A0000000000000000001',
                    'name' => 'Courses',
                    'nameHlc' => self::CREATED_HLC,
                    'isArchived' => true,
                    'isArchivedHlc' => self::UPDATED_HLC,
                    'position' => 'a0',
                    'positionHlc' => self::CREATED_HLC,
                ]],
                'categories' => [[
                    'id' => '01JFZ9C0000000000000000001',
                    'shoppingList' => '01JFZ9A0000000000000000001',
                    'name' => 'Sans catégorie',
                    'nameHlc' => self::CREATED_HLC,
                    'position' => 'a0',
                    'positionHlc' => self::CREATED_HLC,
                    'isDefault' => true,
                ]],
                'items' => [
                    [
                        'id' => '01JFZ9B0000000000000000001',
                        'shoppingList' => '01JFZ9A0000000000000000001',
                        'category' => '01JFZ9C0000000000000000001',
                        'categoryHlc' => self::CREATED_HLC,
                        'label' => '2 L lait',
                        'labelHlc' => self::CREATED_HLC,
                        'isChecked' => true,
                        'isCheckedHlc' => self::UPDATED_HLC,
                        'checkedBy' => $aliceId,
                        'checkedAt' => '2024-12-19T00:24:50+00:00',
                        'updatedBy' => $aliceId,
                        'position' => 'a0',
                        'positionHlc' => self::CREATED_HLC,
                    ],
                    // Rattaché à une catégorie supprimée, citée plus bas.
                    [
                        'id' => '01JFZ9B0000000000000000002',
                        'shoppingList' => '01JFZ9A0000000000000000001',
                        'category' => '01JFZ9C0000000000000000002',
                        'categoryHlc' => self::CREATED_HLC,
                        'label' => 'beurre',
                        'labelHlc' => self::CREATED_HLC,
                        'isChecked' => false,
                        'isCheckedHlc' => self::CREATED_HLC,
                        'checkedBy' => null,
                        'checkedAt' => null,
                        'updatedBy' => $aliceId,
                        'position' => 'a1',
                        'positionHlc' => self::CREATED_HLC,
                    ],
                ],
                'tombstones' => [
                    ['entityType' => 'ShoppingList', 'entityId' => '01JFZ9A0000000000000000002', 'deletedHlc' => self::DELETED_HLC],
                    ['entityType' => 'Category', 'entityId' => '01JFZ9C0000000000000000002', 'deletedHlc' => self::DELETED_HLC],
                    ['entityType' => 'Item', 'entityId' => '01JFZ9B0000000000000000003', 'deletedHlc' => self::DELETED_HLC],
                    ['entityType' => 'Item', 'entityId' => '01JFZ9B0000000000000000004', 'deletedHlc' => self::DELETED_HLC],
                ],
            ],
            $this->getResponseData(),
        );
    }

    public function testReturnsAnEmptySnapshotBeforeAnyOperation(): void
    {
        $this->requestSnapshot();

        self::assertResponseStatusCodeSame(200);
        self::assertSame(
            ['lastServerSequence' => 0, 'shoppingLists' => [], 'categories' => [], 'items' => [], 'tombstones' => []],
            $this->getResponseData(),
        );
    }

    public function testRejectsASnapshotWithoutSession(): void
    {
        $this->plainToken = 'unknown-token';

        $this->requestSnapshot();

        self::assertResponseStatusCodeSame(401);
    }

    /**
     * @return string id du compte d’alice, auteur de tout
     */
    private function createEntities(): string
    {
        $alice = self::getContainer()->get(UserRepository::class)->findOneBy(['username' => 'alice']);
        self::assertNotNull($alice);
        $createdHlc = Hlc::fromString(self::CREATED_HLC);
        $updatedHlc = Hlc::fromString(self::UPDATED_HLC);
        $deletedHlc = Hlc::fromString(self::DELETED_HLC);
        $deletedAt = new \DateTimeImmutable('2024-12-19 00:25:00');

        $shoppingList = new ShoppingList('01JFZ9A0000000000000000001', 'Courses', 'a0', $createdHlc);
        $shoppingList->setIsArchived(true, $updatedHlc);
        $deletedList = new ShoppingList('01JFZ9A0000000000000000002', 'Vacances', 'a1', $createdHlc);
        $deletedList->delete($deletedAt, $deletedHlc);
        $category = new Category('01JFZ9C0000000000000000001', $shoppingList, 'Sans catégorie', 'a0', true, $createdHlc);
        $deletedCategory = new Category('01JFZ9C0000000000000000002', $shoppingList, 'Frais', 'a1', false, $createdHlc);
        $deletedCategory->delete($deletedAt, $deletedHlc);
        $checkedItem = new Item('01JFZ9B0000000000000000001', $shoppingList, $category, '2 L lait', 'a0', $alice, $createdHlc);
        $checkedItem->check($updatedHlc, $alice, new \DateTimeImmutable('2024-12-19 00:24:50'));
        $itemOfDeletedCategory = new Item('01JFZ9B0000000000000000002', $shoppingList, $deletedCategory, 'beurre', 'a1', $alice, $createdHlc);
        $deletedItem = new Item('01JFZ9B0000000000000000003', $shoppingList, $category, 'pain', 'a2', $alice, $createdHlc);
        $deletedItem->delete($deletedAt, $deletedHlc);

        $entityManager = self::getContainer()->get(EntityManagerInterface::class);
        $entityManager->persist(new Operation(
            id: '01JFZA00000000000000000007',
            actionId: '01JFZA00000000000000000007',
            deviceId: self::DEVICE_ID,
            author: $alice,
            kind: OperationKind::DELETE,
            entityType: 'Item',
            entityId: '01JFZ9B0000000000000000004',
            field: null,
            value: null,
            hlc: $deletedHlc,
            previousHlc: $createdHlc,
            serverSequence: 7,
        ));
        $createdEntities = [
            $shoppingList, $deletedList, $category, $deletedCategory, $checkedItem, $itemOfDeletedCategory, $deletedItem,
            new OrphanTombstone('01JFZ9B0000000000000000004', Item::class, $deletedAt, $deletedHlc),
        ];
        foreach ($createdEntities as $createdEntity) {
            $entityManager->persist($createdEntity);
        }
        $entityManager->flush();

        return $alice->getId();
    }

    private function requestSnapshot(): void
    {
        $this->client->request(
            'GET',
            '/api/snapshot',
            server: [
                'HTTP_ACCEPT' => 'application/json',
                'HTTP_AUTHORIZATION' => \sprintf('Bearer %s', $this->plainToken),
            ],
        );
    }
}
