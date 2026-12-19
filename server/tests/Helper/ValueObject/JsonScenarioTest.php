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
