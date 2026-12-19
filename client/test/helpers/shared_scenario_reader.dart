import 'dart:io';

import 'value_object/json_scenario.dart';

/// Lit les scénarios partagés de shared/scenarios/, dont le format est décrit
/// dans shared/scenarios/README.md. Le serveur les lit avec son propre
/// SharedScenarioReader.
class SharedScenarioReader {
  // flutter test s’exécute dans client/, à côté de shared/.
  static const String _scenarioRoot = '../shared/scenarios';

  /// Les scénarios d’une famille, par exemple « sync/hlc », un par fichier,
  /// dans l’ordre des noms de fichiers.
  static List<JsonScenario> readScenarios(String family) {
    final Directory familyDirectory = Directory('$_scenarioRoot/$family');
    final List<File> scenarioFiles = <File>[];
    for (final FileSystemEntity entity in familyDirectory.listSync()) {
      if (entity is File && entity.path.endsWith('.json')) {
        scenarioFiles.add(entity);
      }
    }
    if (scenarioFiles.isEmpty) {
      throw StateError('Aucun scénario trouvé dans ${familyDirectory.path}.');
    }
    scenarioFiles.sort((File first, File second) {
      return first.path.compareTo(second.path);
    });

    final List<JsonScenario> scenarios = <JsonScenario>[];
    for (final File scenarioFile in scenarioFiles) {
      scenarios.add(JsonScenario.fromFile(scenarioFile));
    }

    return scenarios;
  }
}
