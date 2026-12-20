import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/sync/enum/entity_resolution.dart';
import 'package:gollist/domain/sync/enum/entity_status.dart';
import 'package:gollist/domain/sync/enum/field_resolution.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/util/entity_resolver.dart';
import 'package:gollist/domain/sync/util/field_resolver.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

import '../../../helpers/shared_scenario_reader.dart';
import '../../../helpers/value_object/json_scenario.dart';

/// Joue les scénarios partagés de shared/scenarios/sync/resolution/, dont le
/// format est décrit dans shared/scenarios/README.md. Le serveur joue les
/// mêmes fichiers : les deux EntityResolver et les deux FieldResolver
/// doivent aboutir au même état. Seul le serveur détecte les écrasements
/// (CLAUDE.md §7) : les auteurs et les notifications attendues ne sont
/// vérifiés que par lui.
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
  const EntityResolver entityResolver = EntityResolver();
  const FieldResolver fieldResolver = FieldResolver();
  // Valeur et HLC de chaque champ, rangés par entité puis par champ ; une
  // entité absente de cette table est inconnue.
  final Map<String, Map<String, Map<String, Object?>>> fieldStates =
      _readFieldStates(scenario, 'initialState');
  // HLC de la suppression de chaque entité, null si elle n’est pas supprimée.
  final Map<String, String?> deletionHlcs = _readDeletionHlcs(
    scenario,
    'initialState',
  );

  for (final JsonScenario operation in scenario.getObjectList('operations')) {
    final String entityKey = _getEntityKey(operation);
    final Map<String, Map<String, Object?>>? entityFieldStates =
        fieldStates[entityKey];
    final OperationKind operationKind = _readOperationKind(operation);

    EntityStatus entityStatus = EntityStatus.alive;
    if (entityFieldStates == null) {
      entityStatus = EntityStatus.absent;
    } else if (deletionHlcs[entityKey] != null) {
      entityStatus = EntityStatus.deleted;
    }

    final EntityResolution entityResolution = entityResolver.resolve(
      operationKind: operationKind,
      entityStatus: entityStatus,
    );
    if (entityResolution == EntityResolution.keepCurrent) {
      continue;
    }

    final String incomingHlc = operation.getString('hlc');
    switch (operationKind) {
      case OperationKind.create:
        // Une création porte l’objet complet : chaque champ prend le HLC de
        // l’opération.
        final Map<String, Map<String, Object?>> createdFieldStates =
            <String, Map<String, Object?>>{};
        final Map<String, Object?> createdValues = operation
            .getNullableScalarsByName('value');
        for (final MapEntry<String, Object?> createdValue
            in createdValues.entries) {
          createdFieldStates[createdValue.key] = <String, Object?>{
            'value': createdValue.value,
            'hlc': incomingHlc,
          };
        }
        fieldStates[entityKey] = createdFieldStates;
        deletionHlcs[entityKey] = null;
      case OperationKind.delete:
        // Une entité inconnue devient une pierre tombale sans champs.
        if (entityFieldStates == null) {
          fieldStates[entityKey] = <String, Map<String, Object?>>{};
        }
        deletionHlcs[entityKey] = incomingHlc;
      case OperationKind.update:
        if (entityFieldStates == null) {
          fail('${operation.context} : entité modifiée sans être connue.');
        }
        final String field = operation.getString('field');
        final Map<String, Object?>? currentFieldState =
            entityFieldStates[field];
        if (currentFieldState == null) {
          fail('${operation.context} : champ absent de l’entité.');
        }

        final FieldResolution fieldResolution = fieldResolver.resolve(
          currentHlc: Hlc.fromString(currentFieldState['hlc'] as String),
          incomingHlc: Hlc.fromString(incomingHlc),
        );
        if (fieldResolution == FieldResolution.apply) {
          entityFieldStates[field] = <String, Object?>{
            'value': operation.getNullableScalar('value'),
            'hlc': incomingHlc,
          };
        }
    }
  }

  expect(fieldStates, _readFieldStates(scenario, 'expectedState'));
  expect(deletionHlcs, _readDeletionHlcs(scenario, 'expectedState'));
}

/// Le genre est lu par sa valeur du protocole, jamais par son nom
/// (commun.md §2).
OperationKind _readOperationKind(JsonScenario operation) {
  final String kindValue = operation.getString('kind');
  for (final OperationKind operationKind in OperationKind.values) {
    if (operationKind.value == kindValue) {
      return operationKind;
    }
  }

  fail('${operation.context} : genre d’opération « $kindValue » inconnu.');
}

Map<String, Map<String, Map<String, Object?>>> _readFieldStates(
  JsonScenario scenario,
  String key,
) {
  final Map<String, Map<String, Map<String, Object?>>> fieldStates =
      <String, Map<String, Map<String, Object?>>>{};
  for (final JsonScenario entityState in scenario.getObjectList(key)) {
    final String entityKey = _getEntityKey(entityState);
    if (fieldStates.containsKey(entityKey)) {
      fail('${entityState.context} : entité déjà décrite.');
    }

    final Map<String, Map<String, Object?>> entityFieldStates =
        <String, Map<String, Object?>>{};
    final Map<String, JsonScenario> fieldStatesByName = entityState
        .getObjectsByName('fields');
    for (final MapEntry<String, JsonScenario> fieldEntry
        in fieldStatesByName.entries) {
      entityFieldStates[fieldEntry.key] = <String, Object?>{
        'value': fieldEntry.value.getNullableScalar('value'),
        'hlc': fieldEntry.value.getString('hlc'),
      };
    }
    fieldStates[entityKey] = entityFieldStates;
  }

  return fieldStates;
}

Map<String, String?> _readDeletionHlcs(JsonScenario scenario, String key) {
  final Map<String, String?> deletionHlcs = <String, String?>{};
  for (final JsonScenario entityState in scenario.getObjectList(key)) {
    final JsonScenario? deletionState = entityState.getNullableObject(
      'deletion',
    );
    String? deletionHlc;
    if (deletionState != null) {
      deletionHlc = deletionState.getString('hlc');
    }
    deletionHlcs[_getEntityKey(entityState)] = deletionHlc;
  }

  return deletionHlcs;
}

String _getEntityKey(JsonScenario entityState) {
  final String entityType = entityState.getString('entityType');
  final String entityId = entityState.getString('entityId');

  return '$entityType $entityId';
}
