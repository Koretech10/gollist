<?php

declare(strict_types=1);

namespace App\Tests\Shared\Scenario\Sync;

use App\Domain\Sync\Enum\FieldResolution;
use App\Domain\Sync\Enum\OverwriteDetection;
use App\Domain\Sync\Util\FieldResolver;
use App\Domain\Sync\Util\OverwriteDetector;
use App\Domain\Sync\ValueObject\FieldWrite;
use App\Domain\Sync\ValueObject\Hlc;
use App\Tests\Helper\SharedScenarioReader;
use App\Tests\Helper\ValueObject\JsonScenario;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

/**
 * Joue les scénarios partagés de shared/scenarios/sync/resolution/, dont le
 * format est décrit dans shared/scenarios/README.md. Le client joue les
 * mêmes fichiers : les deux FieldResolver doivent aboutir au même état.
 * Seul le serveur détecte les écrasements (CLAUDE.md §7) : les
 * notifications attendues ne sont vérifiées qu’ici.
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
        $fieldResolver = new FieldResolver();
        $overwriteDetector = new OverwriteDetector($fieldResolver);
        $fieldWrites = self::readFieldWrites($scenario, 'initialState');
        $receivedHlcs = [];
        $notifications = [];

        foreach ($scenario->getObjectList('operations') as $operation) {
            $fieldKey = self::getFieldKey(
                $operation->getString('entityType'),
                $operation->getString('entityId'),
                $operation->getString('field'),
            );
            if (!\array_key_exists($fieldKey, $fieldWrites)) {
                self::fail(\sprintf('%s : champ absent de l’état initial.', $operation->getContext()));
            }

            // Le serveur reconnaît une opération déjà reçue à son id et la
            // confirme sans la réappliquer : son HLC, unique, en tient lieu.
            $incomingHlc = $operation->getString('hlc');
            if (\in_array($incomingHlc, $receivedHlcs, true)) {
                continue;
            }
            $receivedHlcs[] = $incomingHlc;

            $currentWrite = $fieldWrites[$fieldKey];
            $incomingWrite = self::createFieldWrite($operation);
            $overwriteDetection = $overwriteDetector->detect(
                currentWrite: $currentWrite,
                incomingWrite: $incomingWrite,
                incomingPreviousHlc: Hlc::fromString($operation->getString('previousHlc')),
            );
            $notification = match ($overwriteDetection) {
                OverwriteDetection::NO_OVERWRITE => null,
                OverwriteDetection::INCOMING_OVERWRITES_CURRENT => self::describeNotification($currentWrite, $incomingWrite),
                OverwriteDetection::CURRENT_OVERWRITES_INCOMING => self::describeNotification($incomingWrite, $currentWrite),
            };
            if (null !== $notification) {
                $notifications[] = $notification;
            }

            $fieldResolution = $fieldResolver->resolve(
                currentHlc: $currentWrite->getHlc(),
                incomingHlc: $incomingWrite->getHlc(),
            );
            if (FieldResolution::APPLY === $fieldResolution) {
                $fieldWrites[$fieldKey] = $incomingWrite;
            }
        }

        $expectedFieldWrites = self::readFieldWrites($scenario, 'expectedState');
        self::assertSame(self::describeFieldWrites($expectedFieldWrites), self::describeFieldWrites($fieldWrites));
        self::assertSame(self::readExpectedNotifications($scenario), $notifications);
    }

    /**
     * Écriture détenue de chaque champ, rangée par entité et par champ.
     *
     * @return array<string, FieldWrite>
     */
    private static function readFieldWrites(JsonScenario $scenario, string $key): array
    {
        $fieldWrites = [];
        foreach ($scenario->getObjectList($key) as $entityState) {
            foreach ($entityState->getObjectsByName('fields') as $field => $fieldState) {
                $fieldKey = self::getFieldKey(
                    $entityState->getString('entityType'),
                    $entityState->getString('entityId'),
                    $field,
                );
                if (\array_key_exists($fieldKey, $fieldWrites)) {
                    self::fail(\sprintf('%s : champ déjà décrit.', $fieldState->getContext()));
                }

                $fieldWrites[$fieldKey] = self::createFieldWrite($fieldState);
            }
        }

        return $fieldWrites;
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
     * Écritures en tableaux, triées par champ, pour les comparer et
     * afficher leurs différences.
     *
     * @param array<string, FieldWrite> $fieldWrites
     *
     * @return array<string, array{value: string|int|float|bool|null, hlc: string, author: string}>
     */
    private static function describeFieldWrites(array $fieldWrites): array
    {
        $describedFieldWrites = [];
        foreach ($fieldWrites as $fieldKey => $fieldWrite) {
            $describedFieldWrites[$fieldKey] = [
                'value' => $fieldWrite->getValue(),
                'hlc' => (string) $fieldWrite->getHlc(),
                'author' => $fieldWrite->getAuthor(),
            ];
        }
        \ksort($describedFieldWrites);

        return $describedFieldWrites;
    }

    /**
     * @return array{recipient: string, overwrittenHlc: string, winningHlc: string}
     */
    private static function describeNotification(FieldWrite $overwrittenWrite, FieldWrite $winningWrite): array
    {
        return [
            'recipient' => $overwrittenWrite->getAuthor(),
            'overwrittenHlc' => (string) $overwrittenWrite->getHlc(),
            'winningHlc' => (string) $winningWrite->getHlc(),
        ];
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

    private static function getFieldKey(string $entityType, string $entityId, string $field): string
    {
        return \sprintf('%s %s %s', $entityType, $entityId, $field);
    }
}
