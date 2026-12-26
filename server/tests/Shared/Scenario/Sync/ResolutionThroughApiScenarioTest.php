<?php

declare(strict_types=1);

namespace App\Tests\Shared\Scenario\Sync;

use App\Domain\Sync\Entity\Notification;
use App\Domain\Sync\Entity\OrphanTombstone;
use App\Domain\Sync\Interface\SyncedEntityInterface;
use App\Domain\Sync\Util\SyncedEntityCatalog;
use App\Domain\Sync\ValueObject\Hlc;
use App\Repository\Sync\OperationRepository;
use App\Repository\User\UserRepository;
use App\Tests\Helper\SharedScenarioReader;
use App\Tests\Helper\UserSessionTrait;
use App\Tests\Helper\ValueObject\JsonScenario;
use Doctrine\ORM\EntityManagerInterface;
use PHPUnit\Framework\Attributes\DataProvider;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;
use Symfony\Component\Clock\Test\ClockSensitiveTrait;

/**
 * Rejoue les scénarios de shared/scenarios/sync/resolution/ de bout en
 * bout : chaque opération est envoyée à POST /api/operations par son
 * auteur, puis l’état et les notifications se lisent en base.
 * FieldResolutionScenarioTest joue les mêmes sur les seuls résolveurs.
 *
 * Un scénario ne décrit que les champs qu’il met en jeu : le test complète
 * les entités créées (liste, catégorie, position…).
 */
class ResolutionThroughApiScenarioTest extends WebTestCase
{
    use ClockSensitiveTrait;
    use UserSessionTrait;

    private const string LIST_ID = '01JFZ9A0000000000000000099';
    private const string CATEGORY_ID = '01JFZ9C0000000000000000099';
    private const string SETUP_DEVICE_ID = '01JFZ8Q3V2N6R4T7W9X0Y1Z2Z9';

    /** @var array<string, string> jeton de session de chaque compte, par identifiant */
    private array $plainTokens = [];

    /** @var array<string, string> id de chaque compte, par identifiant */
    private array $userIds = [];

    /** @var array<string, string> id de chaque opération envoyée, par HLC */
    private array $operationIds = [];

    protected function setUp(): void
    {
        $this->client = self::createClient();
        // Juste après les HLC des scénarios.
        self::mockTime('2024-12-19 00:25:00');
        foreach (['alice', 'bob'] as $username) {
            $this->createUser($username, 'secret-password');
            $this->plainTokens[$username] = $this->openSession($username, 'secret-password');
            $user = self::getContainer()->get(UserRepository::class)->findOneBy(['username' => $username]);
            self::assertNotNull($user);
            $this->userIds[$username] = $user->getId();
        }

        $this->pushCreation('ShoppingList', self::LIST_ID, [], \sprintf('1734567700000-0000-%s', self::SETUP_DEVICE_ID), 'alice');
        $this->pushCreation('Category', self::CATEGORY_ID, [], \sprintf('1734567700000-0001-%s', self::SETUP_DEVICE_ID), 'alice');
    }

    /**
     * @return iterable<string, array{JsonScenario}>
     */
    public static function provideScenarios(): iterable
    {
        return SharedScenarioReader::provideScenarios('sync/resolution');
    }

    #[DataProvider('provideScenarios')]
    public function testFollowsTheSharedScenarioThroughTheApi(JsonScenario $scenario): void
    {
        foreach ($scenario->getObjectList('initialState') as $entityState) {
            $this->createInitialEntity($entityState);
        }
        foreach ($scenario->getObjectList('operations') as $operation) {
            $this->pushScenarioOperation($operation);
        }

        self::getContainer()->get(EntityManagerInterface::class)->clear();
        $expectedEntityCounts = ['ShoppingList' => 1, 'Category' => 1, 'Item' => 0];
        foreach ($scenario->getObjectList('expectedState') as $expectedEntity) {
            if ($this->assertEntityState($expectedEntity)) {
                ++$expectedEntityCounts[$expectedEntity->getString('entityType')];
            }
        }
        foreach (SyncedEntityCatalog::ENTITY_CLASSES as $entityClass) {
            self::assertSame(
                $expectedEntityCounts[$entityClass::getEntityType()],
                self::getContainer()->get(EntityManagerInterface::class)->getRepository($entityClass)->count(),
            );
        }
        self::assertSame(self::readExpectedNotifications($scenario), $this->readNotifications());
    }

    /**
     * Une création écrit tous les champs avec le même HLC et le même auteur.
     */
    private function createInitialEntity(JsonScenario $entityState): void
    {
        self::assertNull($entityState->getNullableObject('deletion'), \sprintf('%s : le test ne sait pas partir d’une entité supprimée.', $entityState->getContext()));
        $fieldValues = [];
        $creations = [];
        foreach ($entityState->getObjectsByName('fields') as $field => $fieldState) {
            $fieldValues[$field] = $fieldState->getNullableScalar('value');
            $creations[$fieldState->getString('hlc')] = $fieldState->getString('author');
        }
        self::assertCount(1, $creations, \sprintf('%s : le test ne sait partir que d’une création.', $entityState->getContext()));

        foreach ($creations as $createdHlc => $author) {
            $this->pushCreation($entityState->getString('entityType'), $entityState->getString('entityId'), $fieldValues, $createdHlc, $author);
        }
    }

    /**
     * @param array<string, string|int|float|bool|null> $fieldValues
     */
    private function pushCreation(string $entityType, string $entityId, array $fieldValues, string $hlc, string $author): void
    {
        $defaultValues = match ($entityType) {
            'ShoppingList' => ['name' => 'Courses', 'isArchived' => false, 'position' => 'a0'],
            'Category' => ['shoppingList' => self::LIST_ID, 'name' => 'Frais', 'position' => 'a0', 'isDefault' => false],
            'Item' => ['shoppingList' => self::LIST_ID, 'category' => self::CATEGORY_ID, 'label' => 'lait', 'isChecked' => false, 'position' => 'a0'],
            default => self::fail(\sprintf('Type d’entité inconnu : %s.', $entityType)),
        };

        $this->pushOperation($author, $hlc, [
            'kind' => 'create',
            'entityType' => $entityType,
            'entityId' => $entityId,
            'value' => [...$defaultValues, ...$fieldValues],
        ]);
    }

    private function pushScenarioOperation(JsonScenario $operation): void
    {
        $kind = $operation->getString('kind');
        $entityType = $operation->getString('entityType');
        $entityId = $operation->getString('entityId');
        $hlc = $operation->getString('hlc');
        $author = $operation->getString('author');
        if ('create' === $kind) {
            $this->pushCreation($entityType, $entityId, $operation->getNullableScalarsByName('value'), $hlc, $author);

            return;
        }

        $operationProperties = [
            'kind' => $kind,
            'entityType' => $entityType,
            'entityId' => $entityId,
            'previousHlc' => $operation->getString('previousHlc'),
        ];
        if ('update' === $kind) {
            $operationProperties['field'] = $operation->getString('field');
            $operationProperties['value'] = $operation->getNullableScalar('value');
        }
        $this->pushOperation($author, $hlc, $operationProperties);
    }

    /**
     * @param array<string, mixed> $operationProperties
     */
    private function pushOperation(string $author, string $hlc, array $operationProperties): void
    {
        // Le même HLC est la même opération, reçue une deuxième fois.
        $this->operationIds[$hlc] ??= \sprintf('01JFZA%020d', \count($this->operationIds) + 1);
        $this->client->request(
            'POST',
            '/api/operations',
            server: [
                'CONTENT_TYPE' => 'application/json',
                'HTTP_ACCEPT' => 'application/json',
                'HTTP_AUTHORIZATION' => \sprintf('Bearer %s', $this->plainTokens[$author]),
            ],
            content: \json_encode(['operations' => [[
                'id' => $this->operationIds[$hlc],
                'actionId' => $this->operationIds[$hlc],
                'deviceId' => Hlc::fromString($hlc)->getDeviceId(),
                'author' => $this->userIds[$author],
                'hlc' => $hlc,
                ...$operationProperties,
            ]]], \JSON_THROW_ON_ERROR),
        );

        self::assertResponseStatusCodeSame(200);
    }

    /**
     * @return bool faux si l’entité n’existe que par sa pierre tombale
     */
    private function assertEntityState(JsonScenario $expectedEntity): bool
    {
        $entityManager = self::getContainer()->get(EntityManagerInterface::class);
        $entityClass = SyncedEntityCatalog::findEntityClass($expectedEntity->getString('entityType'));
        self::assertNotNull($entityClass);
        $entity = $entityManager->find($entityClass, $expectedEntity->getString('entityId'));
        $expectedFields = $expectedEntity->getObjectsByName('fields');
        $expectedDeletion = $expectedEntity->getNullableObject('deletion');

        if ([] === $expectedFields) {
            self::assertNull($entity, $expectedEntity->getContext());
            $orphanTombstone = $entityManager->find(OrphanTombstone::class, $expectedEntity->getString('entityId'));
            self::assertNotNull($orphanTombstone, $expectedEntity->getContext());
            $this->assertDeletion($expectedDeletion, $orphanTombstone->getDeletedHlc());

            return false;
        }

        self::assertInstanceOf(SyncedEntityInterface::class, $entity, $expectedEntity->getContext());
        foreach ($expectedFields as $field => $expectedField) {
            self::assertSame($expectedField->getNullableScalar('value'), $entity->getFieldValue($field), $expectedField->getContext());
            self::assertSame($expectedField->getString('hlc'), (string) $entity->getFieldHlc($field), $expectedField->getContext());
            self::assertSame($expectedField->getString('author'), $this->findAuthor($entity->getFieldHlc($field)), $expectedField->getContext());
        }
        $this->assertDeletion($expectedDeletion, $entity->getDeletedHlc());

        return true;
    }

    private function assertDeletion(?JsonScenario $expectedDeletion, ?Hlc $deletedHlc): void
    {
        self::assertSame($expectedDeletion?->getString('hlc'), null === $deletedHlc ? null : (string) $deletedHlc);
        if (null !== $expectedDeletion && null !== $deletedHlc) {
            self::assertSame($expectedDeletion->getString('author'), $this->findAuthor($deletedHlc));
        }
    }

    /**
     * L’auteur d’une valeur ou d’une suppression se lit dans l’opération
     * qui porte son HLC (CLAUDE.md §7).
     */
    private function findAuthor(Hlc $hlc): ?string
    {
        return self::getContainer()->get(OperationRepository::class)->findOneByHlc($hlc)?->getAuthor()->getUsername();
    }

    /**
     * @return list<array{recipient: string, overwrittenHlc: string, winningHlc: string}>
     */
    private function readNotifications(): array
    {
        $notifications = [];
        $storedNotifications = self::getContainer()->get(EntityManagerInterface::class)
            ->getRepository(Notification::class)
            ->findBy([], ['id' => 'ASC'])
        ;
        foreach ($storedNotifications as $notification) {
            $notifications[] = [
                'recipient' => $notification->getRecipient()->getUsername(),
                'overwrittenHlc' => (string) $notification->getOverwrittenOperation()->getHlc(),
                'winningHlc' => (string) $notification->getWinningOperation()->getHlc(),
            ];
        }

        return $notifications;
    }

    /**
     * @return list<array{recipient: string, overwrittenHlc: string, winningHlc: string}>
     */
    private static function readExpectedNotifications(JsonScenario $scenario): array
    {
        $expectedNotifications = [];
        foreach ($scenario->getObjectList('expectedNotifications') as $expectedNotification) {
            $expectedNotifications[] = [
                'recipient' => $expectedNotification->getString('recipient'),
                'overwrittenHlc' => $expectedNotification->getString('overwrittenHlc'),
                'winningHlc' => $expectedNotification->getString('winningHlc'),
            ];
        }

        return $expectedNotifications;
    }
}
