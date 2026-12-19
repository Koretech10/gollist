<?php

declare(strict_types=1);

namespace App\Tests\Shared\Scenario\Sync;

use App\Domain\Sync\Enum\FieldResolution;
use App\Domain\Sync\Util\FieldResolver;
use App\Domain\Sync\ValueObject\Hlc;
use App\Tests\Helper\SharedScenarioReader;
use App\Tests\Helper\ValueObject\JsonScenario;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

/**
 * Joue les scénarios partagés de shared/scenarios/sync/resolution/, dont le
 * format est décrit dans shared/scenarios/README.md. Le client joue les
 * mêmes fichiers : les deux FieldResolver doivent aboutir au même état.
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
        $fieldStates = self::readFieldStates($scenario, 'initialState');

        foreach ($scenario->getObjectList('operations') as $operation) {
            $fieldKey = self::getFieldKey($operation);
            if (!\array_key_exists($fieldKey, $fieldStates)) {
                self::fail(\sprintf('%s : champ absent de l’état initial.', $operation->getContext()));
            }

            $incomingHlc = Hlc::fromString($operation->getString('hlc'));
            $resolution = $fieldResolver->resolve(
                currentHlc: Hlc::fromString($fieldStates[$fieldKey]['hlc']),
                incomingHlc: $incomingHlc,
            );
            if (FieldResolution::APPLY === $resolution) {
                $fieldStates[$fieldKey] = [
                    'value' => $operation->getNullableScalar('value'),
                    'hlc' => (string) $incomingHlc,
                ];
            }
        }

        $expectedFieldStates = self::readFieldStates($scenario, 'expectedState');
        \ksort($fieldStates);
        \ksort($expectedFieldStates);
        self::assertSame($expectedFieldStates, $fieldStates);
    }

    /**
     * Valeur et HLC de chaque champ, rangés par entité et par champ.
     *
     * @return array<string, array{value: string|int|float|bool|null, hlc: string}>
     */
    private static function readFieldStates(JsonScenario $scenario, string $key): array
    {
        $fieldStates = [];
        foreach ($scenario->getObjectList($key) as $fieldState) {
            $fieldKey = self::getFieldKey($fieldState);
            if (\array_key_exists($fieldKey, $fieldStates)) {
                self::fail(\sprintf('%s : champ déjà décrit.', $fieldState->getContext()));
            }

            $fieldStates[$fieldKey] = [
                'value' => $fieldState->getNullableScalar('value'),
                'hlc' => $fieldState->getString('hlc'),
            ];
        }

        return $fieldStates;
    }

    private static function getFieldKey(JsonScenario $fieldState): string
    {
        return \sprintf(
            '%s %s %s',
            $fieldState->getString('entityType'),
            $fieldState->getString('entityId'),
            $fieldState->getString('field'),
        );
    }
}
