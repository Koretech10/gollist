<?php

declare(strict_types=1);

namespace App\Tests\Shared\Scenario\Sync;

use App\Domain\Sync\Enum\EntityResolution;
use App\Domain\Sync\Enum\EntityStatus;
use App\Domain\Sync\Enum\FieldResolution;
use App\Domain\Sync\Enum\OperationKind;
use App\Domain\Sync\Enum\OverwriteDetection;
use App\Domain\Sync\Util\EntityResolver;
use App\Domain\Sync\Util\FieldResolver;
use App\Domain\Sync\Util\OverwriteDetector;
use App\Domain\Sync\ValueObject\EntityDeletion;
use App\Domain\Sync\ValueObject\FieldWrite;
use App\Domain\Sync\ValueObject\Hlc;
use App\Tests\Helper\SharedScenarioReader;
use App\Tests\Helper\ValueObject\JsonScenario;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

/**
 * Joue les scénarios partagés de shared/scenarios/sync/resolution/, dont le
 * format est décrit dans shared/scenarios/README.md. Le client joue les
 * mêmes fichiers : les deux EntityResolver et les deux FieldResolver
 * doivent aboutir au même état. Seul le serveur détecte les écrasements
 * (CLAUDE.md §7) : les notifications attendues ne sont vérifiées qu’ici.
 *
 * @phpstan-type EntityState array{fields: array<string, FieldWrite>, deletion: ?EntityDeletion}
 * @phpstan-type Notification array{recipient: string, overwrittenHlc: string, winningHlc: string}
 */
class FieldResolutionScenarioTest extends TestCase
{
    /**
     * @return iterable<string, array{JsonScenario}>
     */
    public static function provideScenarios(): iterable
    {
        return SharedScenarioReader::provideScenarios('sync/resolution');
    }

    #[DataProvider('provideScenarios')]
    public function testFollowsTheSharedScenario(JsonScenario $scenario): void
    {
        $entityResolver = new EntityResolver();
        $fieldResolver = new FieldResolver();
        $overwriteDetector = new OverwriteDetector($fieldResolver);
        $entityStates = self::readEntityStates($scenario, 'initialState');
        $receivedHlcs = [];
        $notifications = [];

        foreach ($scenario->getObjectList('operations') as $operation) {
            // Le serveur reconnaît une opération déjà reçue à son id et la
            // confirme sans la réappliquer : son HLC, unique, en tient lieu.
            $incomingHlc = $operation->getString('hlc');
            if (\in_array($incomingHlc, $receivedHlcs, true)) {
                continue;
            }
            $receivedHlcs[] = $incomingHlc;

            $entityKey = self::getEntityKey($operation);
            $entityState = $entityStates[$entityKey] ?? null;
            $operationKind = OperationKind::from($operation->getString('kind'));
            $entityResolution = $entityResolver->resolve($operationKind, self::getEntityStatus($entityState));

            if (EntityResolution::KEEP_CURRENT === $entityResolution) {
                $currentDeletion = $entityState['deletion'] ?? null;
                if (OperationKind::UPDATE === $operationKind && null !== $currentDeletion) {
                    $incomingWrite = self::createFieldWrite($operation);
                    if ($overwriteDetector->isWriteOverwrittenByDeletion($incomingWrite, $currentDeletion)) {
                        $notifications[] = self::describeNotification($incomingWrite, $currentDeletion->getHlc());
                    }
                }

                continue;
            }

            if (OperationKind::CREATE === $operationKind) {
                $entityStates[$entityKey] = self::createEntityState($operation);

                continue;
            }

            if (OperationKind::DELETE === $operationKind) {
                // Une entité inconnue devient une pierre tombale sans champs.
                $currentWrites = $entityState['fields'] ?? [];
                $incomingDeletion = new EntityDeletion(Hlc::fromString($incomingHlc), $operation->getString('author'));
                $overwrittenWrites = $overwriteDetector->detectWritesOverwrittenByDeletion(
                    currentWrites: \array_values($currentWrites),
                    incomingDeletion: $incomingDeletion,
                    incomingPreviousHlc: Hlc::fromString($operation->getString('previousHlc')),
                );
                foreach ($overwrittenWrites as $overwrittenWrite) {
                    $notifications[] = self::describeNotification($overwrittenWrite, $incomingDeletion->getHlc());
                }
                $entityStates[$entityKey] = ['fields' => $currentWrites, 'deletion' => $incomingDeletion];

                continue;
            }

            if (null === $entityState) {
                self::fail(\sprintf('%s : entité modifiée sans être connue.', $operation->getContext()));
            }

            $field = $operation->getString('field');
            $currentWrite = $entityState['fields'][$field] ?? null;
            if (null === $currentWrite) {
                self::fail(\sprintf('%s : champ absent de l’entité.', $operation->getContext()));
            }

            $incomingWrite = self::createFieldWrite($operation);
            $overwriteDetection = $overwriteDetector->detect(
                currentWrite: $currentWrite,
                incomingWrite: $incomingWrite,
                incomingPreviousHlc: Hlc::fromString($operation->getString('previousHlc')),
            );
            $notification = match ($overwriteDetection) {
                OverwriteDetection::NO_OVERWRITE => null,
                OverwriteDetection::INCOMING_OVERWRITES_CURRENT => self::describeNotification($currentWrite, $incomingWrite->getHlc()),
                OverwriteDetection::CURRENT_OVERWRITES_INCOMING => self::describeNotification($incomingWrite, $currentWrite->getHlc()),
            };
            if (null !== $notification) {
                $notifications[] = $notification;
            }

            $fieldResolution = $fieldResolver->resolve(
                currentHlc: $currentWrite->getHlc(),
                incomingHlc: $incomingWrite->getHlc(),
            );
            if (FieldResolution::APPLY === $fieldResolution) {
                $entityStates[$entityKey]['fields'][$field] = $incomingWrite;
            }
        }

        $expectedEntityStates = self::readEntityStates($scenario, 'expectedState');
        self::assertSame(self::describeEntityStates($expectedEntityStates), self::describeEntityStates($entityStates));
        self::assertSame(self::readExpectedNotifications($scenario), $notifications);
    }

    /**
     * État de chaque entité, rangé par type et par id.
     *
     * @return array<string, EntityState>
     */
    private static function readEntityStates(JsonScenario $scenario, string $key): array
    {
        $entityStates = [];
        foreach ($scenario->getObjectList($key) as $entityState) {
            $entityKey = self::getEntityKey($entityState);
            if (\array_key_exists($entityKey, $entityStates)) {
                self::fail(\sprintf('%s : entité déjà décrite.', $entityState->getContext()));
            }

            $fieldWrites = [];
            foreach ($entityState->getObjectsByName('fields') as $field => $fieldState) {
                $fieldWrites[$field] = self::createFieldWrite($fieldState);
            }

            $deletionState = $entityState->getNullableObject('deletion');
            $deletion = null;
            if (null !== $deletionState) {
                $deletion = new EntityDeletion(
                    Hlc::fromString($deletionState->getString('hlc')),
                    $deletionState->getString('author'),
                );
            }

            $entityStates[$entityKey] = ['fields' => $fieldWrites, 'deletion' => $deletion];
        }

        return $entityStates;
    }

    /**
     * Une création porte l’objet complet : chaque champ prend le HLC et
     * l’auteur de l’opération.
     *
     * @return EntityState
     */
    private static function createEntityState(JsonScenario $operation): array
    {
        $fieldWrites = [];
        foreach ($operation->getNullableScalarsByName('value') as $field => $fieldValue) {
            $fieldWrites[$field] = new FieldWrite(
                $fieldValue,
                Hlc::fromString($operation->getString('hlc')),
                $operation->getString('author'),
            );
        }

        return ['fields' => $fieldWrites, 'deletion' => null];
    }

    /**
     * @param ?EntityState $entityState
     */
    private static function getEntityStatus(?array $entityState): EntityStatus
    {
        if (null === $entityState) {
            return EntityStatus::ABSENT;
        }
        if (null !== $entityState['deletion']) {
            return EntityStatus::DELETED;
        }

        return EntityStatus::ALIVE;
    }

    private static function createFieldWrite(JsonScenario $fieldState): FieldWrite
    {
        return new FieldWrite(
            $fieldState->getNullableScalar('value'),
            Hlc::fromString($fieldState->getString('hlc')),
            $fieldState->getString('author'),
        );
    }

    /**
     * États en tableaux, triés par entité et par champ, pour les comparer
     * et afficher leurs différences.
     *
     * @param array<string, EntityState> $entityStates
     *
     * @return array<string, array{fields: array<string, array{value: string|int|float|bool|null, hlc: string, author: string}>, deletion: ?array{hlc: string, author: string}}>
     */
    private static function describeEntityStates(array $entityStates): array
    {
        $describedEntityStates = [];
        foreach ($entityStates as $entityKey => $entityState) {
            $describedFieldWrites = [];
            foreach ($entityState['fields'] as $field => $fieldWrite) {
                $describedFieldWrites[$field] = [
                    'value' => $fieldWrite->getValue(),
                    'hlc' => (string) $fieldWrite->getHlc(),
                    'author' => $fieldWrite->getAuthor(),
                ];
            }
            \ksort($describedFieldWrites);

            $describedDeletion = null;
            if (null !== $entityState['deletion']) {
                $describedDeletion = [
                    'hlc' => (string) $entityState['deletion']->getHlc(),
                    'author' => $entityState['deletion']->getAuthor(),
                ];
            }

            $describedEntityStates[$entityKey] = ['fields' => $describedFieldWrites, 'deletion' => $describedDeletion];
        }
        \ksort($describedEntityStates);

        return $describedEntityStates;
    }

    /**
     * @return Notification
     */
    private static function describeNotification(FieldWrite $overwrittenWrite, Hlc $winningHlc): array
    {
        return [
            'recipient' => $overwrittenWrite->getAuthor(),
            'overwrittenHlc' => (string) $overwrittenWrite->getHlc(),
            'winningHlc' => (string) $winningHlc,
        ];
    }

    /**
     * @return list<Notification>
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

    private static function getEntityKey(JsonScenario $entityState): string
    {
        return \sprintf('%s %s', $entityState->getString('entityType'), $entityState->getString('entityId'));
    }
}
