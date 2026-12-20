import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/sync/enum/field_resolution.dart';
import 'package:gollist/domain/sync/util/field_resolver.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

import '../../../helpers/shared_scenario_reader.dart';
import '../../../helpers/value_object/json_scenario.dart';

/// Joue les scénarios partagés de shared/scenarios/sync/resolution/, dont le
/// format est décrit dans shared/scenarios/README.md. Le serveur joue les
/// mêmes fichiers : les deux FieldResolver doivent aboutir au même état.
/// Seul le serveur détecte les écrasements (CLAUDE.md §7) : l’auteur des
/// valeurs et les notifications attendues ne sont vérifiés que par lui.
void main() {
  for (final JsonScenario scenario in SharedScenarioReader.readScenarios(
    'sync/resolution',
  )) {
    test(scenario.getString('description'), () {
      _playScenario(scenario);
    });
  }
}

void _playScenario(JsonScenario scenario) {
  const FieldResolver fieldResolver = FieldResolver();
  final Map<String, Map<String, Object?>> fieldStates = _readFieldStates(
    scenario,
    'initialState',
  );

  for (final JsonScenario operation in scenario.getObjectList('operations')) {
    final String fieldKey = _getFieldKey(
      entityType: operation.getString('entityType'),
      entityId: operation.getString('entityId'),
      field: operation.getString('field'),
    );
    final Map<String, Object?>? currentFieldState = fieldStates[fieldKey];
    if (currentFieldState == null) {
      fail('${operation.context} : champ absent de l’état initial.');
    }

    final Hlc incomingHlc = Hlc.fromString(operation.getString('hlc'));
    final FieldResolution resolution = fieldResolver.resolve(
      currentHlc: Hlc.fromString(currentFieldState['hlc'] as String),
      incomingHlc: incomingHlc,
    );
    if (resolution == FieldResolution.apply) {
      fieldStates[fieldKey] = <String, Object?>{
        'value': operation.getNullableScalar('value'),
        'hlc': incomingHlc.toString(),
      };
    }
  }

  expect(fieldStates, _readFieldStates(scenario, 'expectedState'));
}

/// Valeur et HLC de chaque champ, rangés par entité et par champ.
Map<String, Map<String, Object?>> _readFieldStates(
  JsonScenario scenario,
  String key,
) {
  final Map<String, Map<String, Object?>> fieldStates =
      <String, Map<String, Object?>>{};
  for (final JsonScenario entityState in scenario.getObjectList(key)) {
    final Map<String, JsonScenario> fieldStatesByName = entityState
        .getObjectsByName('fields');
    for (final MapEntry<String, JsonScenario> fieldEntry
        in fieldStatesByName.entries) {
      final String fieldKey = _getFieldKey(
        entityType: entityState.getString('entityType'),
        entityId: entityState.getString('entityId'),
        field: fieldEntry.key,
      );
      if (fieldStates.containsKey(fieldKey)) {
        fail('${fieldEntry.value.context} : champ déjà décrit.');
      }

      fieldStates[fieldKey] = <String, Object?>{
        'value': fieldEntry.value.getNullableScalar('value'),
        'hlc': fieldEntry.value.getString('hlc'),
      };
    }
  }

  return fieldStates;
}

String _getFieldKey({
  required String entityType,
  required String entityId,
  required String field,
}) {
  return '$entityType $entityId $field';
}
