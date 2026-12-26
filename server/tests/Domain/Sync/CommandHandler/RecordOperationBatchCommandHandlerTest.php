<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\CommandHandler;

use App\Domain\ShoppingList\Entity\Category;
use App\Domain\ShoppingList\Entity\Item;
use App\Domain\ShoppingList\Entity\ShoppingList;
use App\Domain\Sync\Command\RecordOperationBatchCommand;
use App\Domain\Sync\DTO\OperationInput;
use App\Domain\Sync\Entity\Notification;
use App\Domain\Sync\Entity\Operation;
use App\Domain\User\Entity\User;
use App\Domain\User\Enum\UserRole;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Test\KernelTestCase;
use Symfony\Component\Clock\Test\ClockSensitiveTrait;
use Symfony\Component\Messenger\Exception\ValidationFailedException;
use Symfony\Component\Messenger\MessageBusInterface;
use Symfony\Component\Security\Core\Authentication\Token\UsernamePasswordToken;

/**
 * Ce que les scénarios partagés, joués par l’API, ne couvrent pas : le
 * contenu des entités créées et leurs références.
 */
class RecordOperationBatchCommandHandlerTest extends KernelTestCase
{
    use ClockSensitiveTrait;

    // 2026-12-23 10:00:00 UTC, l’heure du serveur pendant les tests.
    private const int NOW_MILLISECONDS = 1798020000000;
    private const string DEVICE_ID = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string ACTION_ID = '01JFZD99999999999999999999';
    private const string ALICE_ID = '01JFZ9T0000000000000000001';
    private const string BOB_ID = '01JFZ9T0000000000000000002';
    private const string LIST_ID = '01JFZ9A0000000000000000001';
    private const string DAIRY_ID = '01JFZ9C0000000000000000001';
    private const string BAKERY_ID = '01JFZ9C0000000000000000002';
    private const string ITEM_ID = '01JFZ9B0000000000000000001';
    private const string UNKNOWN_ID = '01JFZ9Z0000000000000000001';

    private EntityManagerInterface $entityManager;

    private MessageBusInterface $commandBus;

    private int $operationCount = 0;

    private int $hlcCount = 0;

    protected function setUp(): void
    {
        self::mockTime('2026-12-23 10:00:00');
        $this->entityManager = self::getContainer()->get(EntityManagerInterface::class);
        $this->commandBus = self::getContainer()->get('command.bus');
        $this->entityManager->persist(new User(self::ALICE_ID, 'alice', 'Alice', 'hash', UserRole::ROLE_USER));
        $this->entityManager->persist(new User(self::BOB_ID, 'bob', 'Bob', 'hash', UserRole::ROLE_USER));
        $this->entityManager->flush();

        $this->record([
            $this->buildCreation(self::ALICE_ID, 'ShoppingList', self::LIST_ID, ['name' => 'Courses', 'isArchived' => false, 'position' => 'a0']),
            $this->buildCreation(self::ALICE_ID, 'Category', self::DAIRY_ID, ['shoppingList' => self::LIST_ID, 'name' => 'Frais', 'position' => 'a0', 'isDefault' => false]),
            $this->buildCreation(self::ALICE_ID, 'Category', self::BAKERY_ID, ['shoppingList' => self::LIST_ID, 'name' => 'Boulangerie', 'position' => 'a1', 'isDefault' => true]),
        ]);
    }

    public function testCreatesTheListItsCategoriesAndItsItemsFromOneBatch(): void
    {
        $this->record([
            $this->buildCreation(self::ALICE_ID, 'ShoppingList', '01JFZ9A0000000000000000002', ['name' => 'Vacances', 'isArchived' => true, 'position' => 'a1']),
            $this->buildCreation(self::ALICE_ID, 'Category', '01JFZ9C0000000000000000003', ['shoppingList' => '01JFZ9A0000000000000000002', 'name' => 'Sans catégorie', 'position' => 'a0', 'isDefault' => true]),
            $creation = $this->buildCreation(self::ALICE_ID, 'Item', self::ITEM_ID, $this->buildItemValue(['shoppingList' => '01JFZ9A0000000000000000002', 'category' => '01JFZ9C0000000000000000003'])),
        ]);

        $shoppingList = $this->entityManager->find(ShoppingList::class, '01JFZ9A0000000000000000002');
        self::assertSame('Vacances', $shoppingList?->getName());
        self::assertTrue($shoppingList->isArchived());
        self::assertSame('a1', $shoppingList->getPosition());
        $category = $this->entityManager->find(Category::class, '01JFZ9C0000000000000000003');
        self::assertSame('Sans catégorie', $category?->getName());
        self::assertTrue($category->isDefault());
        self::assertSame($shoppingList, $category->getShoppingList());
        $item = $this->getItem();
        self::assertSame('2 L lait', $item->getLabel());
        self::assertSame($category, $item->getCategory());
        self::assertFalse($item->isChecked());
        self::assertSame('alice', $item->getUpdatedBy()->getUsername());
        self::assertSame($creation->hlc, (string) $item->getLabelHlc());
    }

    public function testCreatesACheckedItem(): void
    {
        $this->record([$this->buildCreation(self::ALICE_ID, 'Item', self::ITEM_ID, $this->buildItemValue(['isChecked' => true]))]);

        self::assertTrue($this->getItem()->isChecked());
        self::assertSame('alice', $this->getItem()->getCheckedBy()?->getUsername());
    }

    public function testAppliesTheUpdateOfEachField(): void
    {
        $creation = $this->createItem();
        $this->record([
            $this->buildUpdate(self::ALICE_ID, 'ShoppingList', self::LIST_ID, 'name', 'Marché', $creation->hlc),
            $this->buildUpdate(self::ALICE_ID, 'ShoppingList', self::LIST_ID, 'isArchived', true, $creation->hlc),
            $this->buildUpdate(self::ALICE_ID, 'ShoppingList', self::LIST_ID, 'position', 'b0', $creation->hlc),
            $this->buildUpdate(self::ALICE_ID, 'Category', self::DAIRY_ID, 'name', 'Crèmerie', $creation->hlc),
            $this->buildUpdate(self::ALICE_ID, 'Category', self::DAIRY_ID, 'position', 'b1', $creation->hlc),
            $this->buildUpdate(self::ALICE_ID, 'Item', self::ITEM_ID, 'label', '1 pack lait', $creation->hlc),
            $this->buildUpdate(self::ALICE_ID, 'Item', self::ITEM_ID, 'category', self::BAKERY_ID, $creation->hlc),
            $this->buildUpdate(self::ALICE_ID, 'Item', self::ITEM_ID, 'position', 'b2', $creation->hlc),
        ]);

        $shoppingList = $this->entityManager->find(ShoppingList::class, self::LIST_ID);
        self::assertSame('Marché', $shoppingList?->getName());
        self::assertTrue($shoppingList->isArchived());
        self::assertSame('b0', $shoppingList->getPosition());
        $category = $this->entityManager->find(Category::class, self::DAIRY_ID);
        self::assertSame('Crèmerie', $category?->getName());
        self::assertSame('b1', $category->getPosition());
        self::assertSame('1 pack lait', $this->getItem()->getLabel());
        self::assertSame(self::BAKERY_ID, $this->getItem()->getCategory()->getId());
        self::assertSame('b2', $this->getItem()->getPosition());
    }

    public function testDatesACheckFromItsHlcAndForgetsItWhenUnchecked(): void
    {
        $creation = $this->createItem();
        $check = $this->buildUpdate(self::BOB_ID, 'Item', self::ITEM_ID, 'isChecked', true, $creation->hlc, millisecondsAgo: 3_600_000);
        // Plus ancien que la création, ce cochage ne s’applique pas.
        $this->record([$check]);
        self::assertFalse($this->getItem()->isChecked());

        $check = $this->buildUpdate(self::BOB_ID, 'Item', self::ITEM_ID, 'isChecked', true, $creation->hlc);
        $this->record([$check]);
        self::assertTrue($this->getItem()->isChecked());
        self::assertSame('bob', $this->getItem()->getCheckedBy()?->getUsername());
        self::assertSame('2026-12-23 10:00:00', $this->getItem()->getCheckedAt()?->format('Y-m-d H:i:s'));

        $this->record([$this->buildUpdate(self::ALICE_ID, 'Item', self::ITEM_ID, 'isChecked', false, $check->hlc)]);
        self::assertFalse($this->getItem()->isChecked());
        self::assertNull($this->getItem()->getCheckedBy());
    }

    public function testKeepsTheAuthorOfTheLatestWriteWhenAnOlderOneArrives(): void
    {
        $creation = $this->createItem();
        $olderUpdate = $this->buildUpdate(self::ALICE_ID, 'Item', self::ITEM_ID, 'position', 'b0', $creation->hlc);
        $latestUpdate = $this->buildUpdate(self::BOB_ID, 'Item', self::ITEM_ID, 'label', '1 pack lait', $creation->hlc);

        $this->record([$latestUpdate]);
        $this->record([$olderUpdate]);

        self::assertSame('b0', $this->getItem()->getPosition());
        self::assertSame('bob', $this->getItem()->getUpdatedBy()->getUsername());
    }

    public function testKeepsAnItemAddedToADeletedCategory(): void
    {
        $this->record([$this->buildDeletion(self::ALICE_ID, 'Category', self::DAIRY_ID)]);
        $this->record([$this->buildCreation(self::BOB_ID, 'Item', self::ITEM_ID, $this->buildItemValue([]))]);

        self::assertSame(self::DAIRY_ID, $this->getItem()->getCategory()->getId());
        self::assertTrue($this->getItem()->getCategory()->isDeleted());
        self::assertSame(0, $this->entityManager->getRepository(Notification::class)->count());
    }

    public function testRefusesAnOperationThatRefersToAnUnknownEntity(): void
    {
        $this->record([
            $this->buildCreation(self::ALICE_ID, 'Category', '01JFZ9C0000000000000000003', ['shoppingList' => self::UNKNOWN_ID, 'name' => 'Frais', 'position' => 'a0', 'isDefault' => false]),
            $this->buildCreation(self::ALICE_ID, 'Item', '01JFZ9B0000000000000000002', $this->buildItemValue(['shoppingList' => self::UNKNOWN_ID, 'category' => self::UNKNOWN_ID])),
            $this->buildCreation(self::ALICE_ID, 'Item', '01JFZ9B0000000000000000003', $this->buildItemValue(['category' => self::UNKNOWN_ID])),
        ]);
        $creation = $this->createItem();
        $this->record([$this->buildUpdate(self::BOB_ID, 'Item', self::ITEM_ID, 'category', self::UNKNOWN_ID, $creation->hlc)]);

        self::assertNull($this->entityManager->find(Category::class, '01JFZ9C0000000000000000003'));
        self::assertSame(1, $this->entityManager->getRepository(Item::class)->count());
        self::assertSame(self::DAIRY_ID, $this->getItem()->getCategory()->getId());
        self::assertSame($creation->hlc, (string) $this->getItem()->getCategoryHlc());
        self::assertSame(0, $this->entityManager->getRepository(Notification::class)->count());
        // Refusées, les opérations restent au journal pour les autres appareils.
        self::assertSame(8, $this->entityManager->getRepository(Operation::class)->count());
    }

    public function testRefusesACategoryOfAnotherList(): void
    {
        $creation = $this->createItem();
        $this->record([
            $this->buildCreation(self::ALICE_ID, 'ShoppingList', '01JFZ9A0000000000000000002', ['name' => 'Vacances', 'isArchived' => false, 'position' => 'a1']),
            $this->buildCreation(self::ALICE_ID, 'Category', '01JFZ9C0000000000000000003', ['shoppingList' => '01JFZ9A0000000000000000002', 'name' => 'Frais', 'position' => 'a0', 'isDefault' => false]),
        ]);

        $foreignOperations = [
            $this->buildUpdate(self::ALICE_ID, 'Item', self::ITEM_ID, 'category', '01JFZ9C0000000000000000003', $creation->hlc),
            $this->buildCreation(self::ALICE_ID, 'Item', '01JFZ9B0000000000000000002', $this->buildItemValue(['category' => '01JFZ9C0000000000000000003'])),
        ];
        foreach ($foreignOperations as $foreignOperation) {
            $this->assertRefusesTheCategoryOf([$foreignOperation], 'operations[0].value');
        }
    }

    public function testRefusesACategoryOfAnotherListCreatedInTheSameBatch(): void
    {
        $this->assertRefusesTheCategoryOf([
            $this->buildCreation(self::ALICE_ID, 'ShoppingList', '01JFZ9A0000000000000000002', ['name' => 'Vacances', 'isArchived' => false, 'position' => 'a1']),
            $this->buildCreation(self::ALICE_ID, 'Category', '01JFZ9C0000000000000000003', ['shoppingList' => '01JFZ9A0000000000000000002', 'name' => 'Frais', 'position' => 'a0', 'isDefault' => false]),
            $this->buildCreation(self::ALICE_ID, 'Item', self::ITEM_ID, $this->buildItemValue(['category' => '01JFZ9C0000000000000000003'])),
        ], 'operations[2].value');
    }

    public function testAppliesAnOperationSentTwiceOnlyOnce(): void
    {
        $creation = $this->createItem();
        $this->record([$this->buildUpdate(self::ALICE_ID, 'Item', self::ITEM_ID, 'label', 'pain', $creation->hlc)]);
        $concurrentUpdate = $this->buildUpdate(self::BOB_ID, 'Item', self::ITEM_ID, 'label', '1 pack lait', $creation->hlc);

        $this->record([$concurrentUpdate]);
        $this->record([$concurrentUpdate]);

        self::assertSame(1, $this->entityManager->getRepository(Notification::class)->count());
    }

    /**
     * Une création écrit tous les champs de l’article d’une seule opération :
     * son auteur n’est prévenu qu’une fois.
     */
    public function testNotifiesTheAuthorOfAnOverwrittenCreationOnce(): void
    {
        $this->createItem();
        $this->record([$this->buildDeletion(self::BOB_ID, 'Item', self::ITEM_ID, previousHlc: $this->buildHlc(3_600_000))]);

        $notifications = $this->entityManager->getRepository(Notification::class)->findAll();
        self::assertCount(1, $notifications);
        self::assertSame('alice', $notifications[0]->getRecipient()->getUsername());
        self::assertFalse($notifications[0]->isRead());
    }

    /**
     * @param non-empty-list<OperationInput> $operations
     */
    private function assertRefusesTheCategoryOf(array $operations, string $expectedPropertyPath): void
    {
        $recordedOperationCount = $this->entityManager->getRepository(Operation::class)->count();
        try {
            $this->record($operations);
            self::fail('Le lot aurait dû être refusé.');
        } catch (ValidationFailedException $validationFailedException) {
            $violations = $validationFailedException->getViolations();
            self::assertCount(1, $violations);
            self::assertSame($expectedPropertyPath, $violations->get(0)->getPropertyPath());
        }
        self::assertSame($recordedOperationCount, $this->entityManager->getRepository(Operation::class)->count());
    }

    private function createItem(): OperationInput
    {
        $creation = $this->buildCreation(self::ALICE_ID, 'Item', self::ITEM_ID, $this->buildItemValue([]));
        $this->record([$creation]);

        return $creation;
    }

    private function getItem(): Item
    {
        $item = $this->entityManager->find(Item::class, self::ITEM_ID);
        self::assertNotNull($item);

        return $item;
    }

    /**
     * Enregistre un lot, envoyé par l’auteur de ses opérations.
     *
     * @param non-empty-list<OperationInput> $operations
     */
    private function record(array $operations): void
    {
        $author = $this->entityManager->find(User::class, $operations[0]->author);
        self::assertNotNull($author);
        self::getContainer()->get('security.token_storage')->setToken(new UsernamePasswordToken($author, 'main', $author->getRoles()));

        $this->commandBus->dispatch(new RecordOperationBatchCommand($author->getId(), $operations));
        // L’état relu ensuite est celui de la base.
        $this->entityManager->clear();
    }

    /**
     * @param array<string, string|bool> $createdValue
     */
    private function buildCreation(string $authorId, string $entityType, string $entityId, array $createdValue): OperationInput
    {
        return new OperationInput(
            id: $this->buildOperationId(),
            actionId: self::ACTION_ID,
            deviceId: self::DEVICE_ID,
            author: $authorId,
            kind: 'create',
            entityType: $entityType,
            entityId: $entityId,
            value: $createdValue,
            hlc: $this->buildHlc(0),
        );
    }

    private function buildUpdate(string $authorId, string $entityType, string $entityId, string $field, string|bool $value, string $previousHlc, int $millisecondsAgo = 0): OperationInput
    {
        return new OperationInput(
            id: $this->buildOperationId(),
            actionId: self::ACTION_ID,
            deviceId: self::DEVICE_ID,
            author: $authorId,
            kind: 'update',
            entityType: $entityType,
            entityId: $entityId,
            field: $field,
            value: $value,
            hlc: $this->buildHlc($millisecondsAgo),
            previousHlc: $previousHlc,
        );
    }

    private function buildDeletion(string $authorId, string $entityType, string $entityId, ?string $previousHlc = null): OperationInput
    {
        return new OperationInput(
            id: $this->buildOperationId(),
            actionId: self::ACTION_ID,
            deviceId: self::DEVICE_ID,
            author: $authorId,
            kind: 'delete',
            entityType: $entityType,
            entityId: $entityId,
            hlc: $this->buildHlc(0),
            previousHlc: $previousHlc ?? $this->buildHlc(0),
        );
    }

    /**
     * Un article de la liste, dans « Frais ».
     *
     * @param array<string, string|bool> $itemOverrides
     *
     * @return array<string, string|bool>
     */
    private function buildItemValue(array $itemOverrides): array
    {
        return [
            'shoppingList' => self::LIST_ID,
            'category' => self::DAIRY_ID,
            'label' => '2 L lait',
            'isChecked' => false,
            'position' => 'a0',
            ...$itemOverrides,
        ];
    }

    private function buildOperationId(): string
    {
        return \sprintf('01JFZD%020d', ++$this->operationCount);
    }

    /**
     * Le compteur rend chaque HLC unique, et plus récent que les précédents
     * de la même milliseconde.
     */
    private function buildHlc(int $millisecondsAgo): string
    {
        return \sprintf('%d-%04d-%s', self::NOW_MILLISECONDS - $millisecondsAgo, ++$this->hlcCount, self::DEVICE_ID);
    }
}
