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
    final Map<String, Object?>? currentFieldState =
        fieldStates[_getFieldKey(operation)];
    if (currentFieldState == null) {
      fail('${operation.context} : champ absent de l’état initial.');
    }

    final Hlc incomingHlc = Hlc.fromString(operation.getString('hlc'));
    final FieldResolution resolution = fieldResolver.resolve(
      currentHlc: Hlc.fromString(currentFieldState['hlc'] as String),
      incomingHlc: incomingHlc,
    );
    if (resolution == FieldResolution.apply) {
      fieldStates[_getFieldKey(operation)] = <String, Object?>{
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
  for (final JsonScenario fieldState in scenario.getObjectList(key)) {
    final String fieldKey = _getFieldKey(fieldState);
    if (fieldStates.containsKey(fieldKey)) {
      fail('${fieldState.context} : champ déjà décrit.');
    }

    fieldStates[fieldKey] = <String, Object?>{
      'value': fieldState.getNullableScalar('value'),
      'hlc': fieldState.getString('hlc'),
    };
  }

  return fieldStates;
}

String _getFieldKey(JsonScenario fieldState) {
  final String entityType = fieldState.getString('entityType');
  final String entityId = fieldState.getString('entityId');
  final String field = fieldState.getString('field');

  return '$entityType $entityId $field';
}
