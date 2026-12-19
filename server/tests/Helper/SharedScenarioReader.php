<?php

declare(strict_types=1);

namespace App\Tests\Helper;

use App\Tests\Helper\ValueObject\JsonScenario;

/**
 * Lit les scénarios partagés de shared/scenarios/, dont le format est décrit
 * dans shared/scenarios/README.md. Le client les lit avec son propre
 * SharedScenarioReader.
 */
class SharedScenarioReader
{
    /**
     * Jeux de données d’un #[DataProvider] : un scénario par fichier de la
     * famille, nommé par sa description.
     *
     * @param string $family dossier de la famille, par exemple « sync/hlc »
     *
     * @return iterable<string, array{JsonScenario}>
     */
    public static function provideScenarios(string $family): iterable
    {
        $familyDirectory = \sprintf('%s/%s', self::getScenarioRoot(), $family);
        $scenarioPaths = \glob(\sprintf('%s/*.json', $familyDirectory));
        if (false === $scenarioPaths || [] === $scenarioPaths) {
            throw new \RuntimeException(\sprintf('Aucun scénario trouvé dans %s : shared/ est-il monté dans le conteneur ?', $familyDirectory));
        }

        foreach ($scenarioPaths as $scenarioPath) {
            $scenario = JsonScenario::fromFile($scenarioPath);
            yield $scenario->getString('description') => [$scenario];
        }
    }

    /**
     * shared/ est à côté du projet Symfony (server/) dans le dépôt, et monté
     * à côté de /app dans le conteneur (ops/compose.override.yaml). La racine
     * du projet se déduit de la place de ce fichier, comme dans
     * tests/bootstrap.php : les utilitaires de test sont toujours dans
     * tests/Helper/ (docs/normes/server.md §13).
     */
    private static function getScenarioRoot(): string
    {
        $projectDirectory = \dirname(__DIR__, 2);

        return \sprintf('%s/shared/scenarios', \rtrim(\dirname($projectDirectory), '/'));
    }
}
