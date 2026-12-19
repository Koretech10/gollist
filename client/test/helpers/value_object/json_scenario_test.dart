import 'package:flutter_test/flutter_test.dart';

import 'json_scenario.dart';

/// JsonScenario doit lire un scénario exactement comme son équivalent PHP :
/// un fichier accepté d’un côté et refusé de l’autre fausserait le contrat
/// des scénarios partagés.
void main() {
  test('lit les objets et les listes vides', () {
    final JsonScenario scenario = JsonScenario.fromJson(
      '{"devices": {}, "steps": []}',
      'scénario',
    );

    expect(scenario.getObjectsByName('devices'), isEmpty);
    expect(scenario.getObjectList('steps'), isEmpty);
  });

  test('refuse une liste vide à la place du scénario', () {
    expect(
      () => JsonScenario.fromJson('[]', 'scénario'),
      throwsA(isA<FormatException>()),
    );
  });

  test('lit les valeurs simples', () {
    final JsonScenario scenario = JsonScenario.fromJson(
      '{"label": "lait", "isChecked": true, "count": 2, "weight": 1.5, '
          '"checkedBy": null}',
      'scénario',
    );

    expect(scenario.getNullableScalar('label'), 'lait');
    expect(scenario.getNullableScalar('isChecked'), isTrue);
    expect(scenario.getNullableScalar('count'), 2);
    expect(scenario.getNullableScalar('weight'), 1.5);
    expect(scenario.getNullableScalar('checkedBy'), isNull);
  });

  group('refuse une valeur qui n’est pas simple', () {
    final Map<String, String> nonScalarJsonByDescription = <String, String>{
      'clé manquante': '{}',
      'objet': '{"value": {}}',
      'liste': '{"value": []}',
    };

    for (final MapEntry<String, String> nonScalarCase
        in nonScalarJsonByDescription.entries) {
      test(nonScalarCase.key, () {
        expect(() {
          JsonScenario.fromJson(
            nonScalarCase.value,
            'scénario',
          ).getNullableScalar('value');
        }, throwsA(isA<FormatException>()));
      });
    }
  });

  group('distingue un objet d’une liste', () {
    final List<_SwappedJsonCase> swappedJsonCases = <_SwappedJsonCase>[
      _SwappedJsonCase(
        description: 'liste vide à la place des appareils',
        scenarioJson: '{"devices": []}',
        key: 'devices',
        expectedJsonType: 'object',
      ),
      _SwappedJsonCase(
        description: 'liste d’objets à la place des appareils',
        scenarioJson: '{"devices": [{}]}',
        key: 'devices',
        expectedJsonType: 'object',
      ),
      _SwappedJsonCase(
        description: 'objet vide à la place des étapes',
        scenarioJson: '{"steps": {}}',
        key: 'steps',
        expectedJsonType: 'list',
      ),
      _SwappedJsonCase(
        description: 'objet à la place des étapes',
        scenarioJson: '{"steps": {"first": {}}}',
        key: 'steps',
        expectedJsonType: 'list',
      ),
    ];

    for (final _SwappedJsonCase swappedJsonCase in swappedJsonCases) {
      test(swappedJsonCase.description, () {
        expect(() {
          final JsonScenario scenario = JsonScenario.fromJson(
            swappedJsonCase.scenarioJson,
            'scénario',
          );
          if (swappedJsonCase.expectedJsonType == 'object') {
            scenario.getObjectsByName(swappedJsonCase.key);
          } else {
            scenario.getObjectList(swappedJsonCase.key);
          }
        }, throwsA(isA<FormatException>()));
      });
    }
  });
}

class _SwappedJsonCase {
  _SwappedJsonCase({
    required this.description,
    required this.scenarioJson,
    required this.key,
    required this.expectedJsonType,
  });

  final String description;
  final String scenarioJson;

  /// Clé lue dans le scénario.
  final String key;

  /// `object` ou `list` : le type JSON attendu pour [key].
  final String expectedJsonType;
}
