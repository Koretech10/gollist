<?php

declare(strict_types=1);

namespace App\Tests\Helper\ValueObject;

use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

/**
 * JsonScenario doit lire un scénario exactement comme son équivalent Dart :
 * un fichier accepté d’un côté et refusé de l’autre fausserait le contrat
 * des scénarios partagés.
 */
class JsonScenarioTest extends TestCase
{
    public function testReadsEmptyObjectsAndLists(): void
    {
        $scenario = JsonScenario::fromJson('{"devices": {}, "steps": []}', 'scénario');

        self::assertSame([], $scenario->getObjectsByName('devices'));
        self::assertSame([], $scenario->getObjectList('steps'));
    }

    public function testRejectsAnEmptyListAsAScenario(): void
    {
        $this->expectException(\UnexpectedValueException::class);

        JsonScenario::fromJson('[]', 'scénario');
    }

    public function testReadsScalarValues(): void
    {
        $scenario = JsonScenario::fromJson('{"label": "lait", "isChecked": true, "count": 2, "weight": 1.5, "checkedBy": null}', 'scénario');

        self::assertSame('lait', $scenario->getNullableScalar('label'));
        self::assertTrue($scenario->getNullableScalar('isChecked'));
        self::assertSame(2, $scenario->getNullableScalar('count'));
        self::assertSame(1.5, $scenario->getNullableScalar('weight'));
        self::assertNull($scenario->getNullableScalar('checkedBy'));
    }

    public function testReadsANullableObject(): void
    {
        $scenario = JsonScenario::fromJson('{"deletion": {"author": "alice"}, "noDeletion": null}', 'scénario');

        self::assertSame('alice', $scenario->getNullableObject('deletion')?->getString('author'));
        self::assertNull($scenario->getNullableObject('noDeletion'));
    }

    #[DataProvider('provideNonObjectValues')]
    public function testRejectsANonObjectValue(string $scenarioJson): void
    {
        $this->expectException(\UnexpectedValueException::class);

        JsonScenario::fromJson($scenarioJson, 'scénario')->getNullableObject('value');
    }

    /**
     * @return iterable<string, array{string}>
     */
    public static function provideNonObjectValues(): iterable
    {
        yield 'clé manquante' => ['{}'];
        yield 'chaîne' => ['{"value": "lait"}'];
        yield 'liste' => ['{"value": []}'];
    }

    public function testReadsScalarValuesByName(): void
    {
        $scenario = JsonScenario::fromJson('{"value": {"label": "lait", "isChecked": false, "checkedBy": null}}', 'scénario');

        self::assertSame(
            ['label' => 'lait', 'isChecked' => false, 'checkedBy' => null],
            $scenario->getNullableScalarsByName('value'),
        );
    }

    public function testRejectsANonScalarValueByName(): void
    {
        $this->expectException(\UnexpectedValueException::class);

        JsonScenario::fromJson('{"value": {"label": {}}}', 'scénario')->getNullableScalarsByName('value');
    }

    #[DataProvider('provideNonScalarValues')]
    public function testRejectsANonScalarValue(string $scenarioJson): void
    {
        $this->expectException(\UnexpectedValueException::class);

        JsonScenario::fromJson($scenarioJson, 'scénario')->getNullableScalar('value');
    }

    /**
     * @return iterable<string, array{string}>
     */
    public static function provideNonScalarValues(): iterable
    {
        yield 'clé manquante' => ['{}'];
        yield 'objet' => ['{"value": {}}'];
        yield 'liste' => ['{"value": []}'];
    }

    #[DataProvider('provideListsAndObjectsSwapped')]
    public function testDistinguishesAnObjectFromAList(string $scenarioJson, string $key, string $expectedJsonType): void
    {
        $this->expectException(\UnexpectedValueException::class);

        $scenario = JsonScenario::fromJson($scenarioJson, 'scénario');
        match ($expectedJsonType) {
            'object' => $scenario->getObjectsByName($key),
            'list' => $scenario->getObjectList($key),
            default => self::fail(\sprintf('Type JSON « %s » inconnu.', $expectedJsonType)),
        };
    }

    /**
     * @return iterable<string, array{string, string, string}>
     */
    public static function provideListsAndObjectsSwapped(): iterable
    {
        yield 'liste vide à la place des appareils' => ['{"devices": []}', 'devices', 'object'];
        yield 'liste d’objets à la place des appareils' => ['{"devices": [{}]}', 'devices', 'object'];
        yield 'objet vide à la place des étapes' => ['{"steps": {}}', 'steps', 'list'];
        yield 'objet à la place des étapes' => ['{"steps": {"first": {}}}', 'steps', 'list'];
    }
}
