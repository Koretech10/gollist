import 'package:flutter_test/flutter_test.dart';

import 'json_scenario.dart';
import 'swapped_json_case.dart';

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

  test('lit un objet ou null', () {
    final JsonScenario scenario = JsonScenario.fromJson(
      '{"deletion": {"author": "alice"}, "noDeletion": null}',
      'scénario',
    );

    expect(
      scenario.getNullableObject('deletion')?.getString('author'),
      'alice',
    );
    expect(scenario.getNullableObject('noDeletion'), isNull);
  });

  group('refuse une valeur qui n’est ni un objet ni null', () {
    final Map<String, String> nonObjectJsonByDescription = <String, String>{
      'clé manquante': '{}',
      'chaîne': '{"value": "lait"}',
      'liste': '{"value": []}',
    };

    for (final MapEntry<String, String> nonObjectCase
        in nonObjectJsonByDescription.entries) {
      test(nonObjectCase.key, () {
        expect(() {
          JsonScenario.fromJson(
            nonObjectCase.value,
            'scénario',
          ).getNullableObject('value');
        }, throwsA(isA<FormatException>()));
      });
    }
  });

  test('lit des valeurs simples rangées par nom', () {
    final JsonScenario scenario = JsonScenario.fromJson(
      '{"value": {"label": "lait", "isChecked": false, "checkedBy": null}}',
      'scénario',
    );

    expect(scenario.getNullableScalarsByName('value'), <String, Object?>{
      'label': 'lait',
      'isChecked': false,
      'checkedBy': null,
    });
  });

  test('refuse une valeur rangée par nom qui n’est pas simple', () {
    expect(() {
      JsonScenario.fromJson(
        '{"value": {"label": {}}}',
        'scénario',
      ).getNullableScalarsByName('value');
    }, throwsA(isA<FormatException>()));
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
    final List<SwappedJsonCase> swappedJsonCases = <SwappedJsonCase>[
      SwappedJsonCase(
        description: 'liste vide à la place des appareils',
        scenarioJson: '{"devices": []}',
        key: 'devices',
        expectedJsonType: 'object',
      ),
      SwappedJsonCase(
        description: 'liste d’objets à la place des appareils',
        scenarioJson: '{"devices": [{}]}',
        key: 'devices',
        expectedJsonType: 'object',
      ),
      SwappedJsonCase(
        description: 'objet vide à la place des étapes',
        scenarioJson: '{"steps": {}}',
        key: 'steps',
        expectedJsonType: 'list',
      ),
      SwappedJsonCase(
        description: 'objet à la place des étapes',
        scenarioJson: '{"steps": {"first": {}}}',
        key: 'steps',
        expectedJsonType: 'list',
      ),
    ];

    for (final SwappedJsonCase swappedJsonCase in swappedJsonCases) {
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
