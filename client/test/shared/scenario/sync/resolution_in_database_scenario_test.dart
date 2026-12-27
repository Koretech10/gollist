import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/sync/value_object/synced_entity_state.dart';

import '../../../helpers/local_writer_fixture.dart';
import '../../../helpers/operation_factory.dart';
import '../../../helpers/shared_scenario_reader.dart';
import '../../../helpers/value_object/json_scenario.dart';

/// Rejoue les scénarios de shared/scenarios/sync/resolution/ dans la base
/// locale, par OperationApplier : l’équivalent de
/// ResolutionThroughApiScenarioTest côté serveur.
/// field_resolution_scenario_test.dart joue les mêmes sur les seuls
/// résolveurs.
void main() {
  const String setupDeviceId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2Z9';

  late LocalWriterFixture fixture;
  late OperationFactory operationFactory;

  setUp(() async {
    fixture = LocalWriterFixture();
    operationFactory = OperationFactory();
    await fixture.operationApplier.apply(
      operationFactory.create(
        entityType: 'ShoppingList',
        entityId: OperationFactory.shoppingListId,
        hlc: '1734567700000-0000-$setupDeviceId',
      ),
    );
    await fixture.operationApplier.apply(
      operationFactory.create(
        entityType: 'Category',
        entityId: OperationFactory.categoryId,
        hlc: '1734567700000-0001-$setupDeviceId',
      ),
    );
  });

  tearDown(() async {
    await fixture.close();
  });

  Operation createInitialEntity(JsonScenario entityState) {
    final Map<String, Object?> fieldValues = <String, Object?>{};
    final Set<String> hlcs = <String>{};
    for (final MapEntry<String, JsonScenario> fieldEntry
        in entityState.getObjectsByName('fields').entries) {
      fieldValues[fieldEntry.key] = fieldEntry.value.getNullableScalar('value');
      hlcs.add(fieldEntry.value.getString('hlc'));
    }

    return operationFactory.create(
      entityType: entityState.getString('entityType'),
      entityId: entityState.getString('entityId'),
      fieldValues: fieldValues,
      hlc: hlcs.single,
    );
  }

  Operation createOperation(JsonScenario operation) {
    final String entityType = operation.getString('entityType');
    final String entityId = operation.getString('entityId');
    final String hlc = operation.getString('hlc');

    switch (operation.getString('kind')) {
      case 'create':
        return operationFactory.create(
          entityType: entityType,
          entityId: entityId,
          fieldValues: operation.getNullableScalarsByName('value'),
          hlc: hlc,
        );
      case 'update':
        return operationFactory.update(
          entityType: entityType,
          entityId: entityId,
          field: operation.getString('field'),
          value: operation.getNullableScalar('value'),
          hlc: hlc,
        );
      case 'delete':
        return operationFactory.delete(
          entityType: entityType,
          entityId: entityId,
          hlc: hlc,
        );
    }

    fail('${operation.context} : genre d’opération inconnu.');
  }

  Future<void> expectEntityState(JsonScenario expectedEntity) async {
    final String entityId = expectedEntity.getString('entityId');
    final SyncedEntityState? entityState = await fixture.entityRepositoryLocator
        .getRepository(expectedEntity.getString('entityType'))
        .findState(entityId);
    final Map<String, JsonScenario> expectedFields = expectedEntity
        .getObjectsByName('fields');
    final String? expectedDeletionHlc = expectedEntity
        .getNullableObject('deletion')
        ?.getString('hlc');

    if (expectedFields.isEmpty) {
      expect(entityState, isNull, reason: expectedEntity.context);
      final OrphanTombstone orphanTombstone = await fixture.database
          .select(fixture.database.orphanTombstoneTable)
          .getSingle();
      expect(orphanTombstone.entityId, entityId);
      expect(orphanTombstone.deletedHlc.toString(), expectedDeletionHlc);
      return;
    }

    if (entityState == null) {
      fail('${expectedEntity.context} : entité absente de la base.');
    }
    for (final MapEntry<String, JsonScenario> fieldEntry
        in expectedFields.entries) {
      expect(
        entityState.getFieldValue(fieldEntry.key),
        fieldEntry.value.getNullableScalar('value'),
        reason: fieldEntry.value.context,
      );
      expect(
        entityState.getFieldHlc(fieldEntry.key).toString(),
        fieldEntry.value.getString('hlc'),
        reason: fieldEntry.value.context,
      );
    }
    expect(entityState.deletedHlc?.toString(), expectedDeletionHlc);
  }

  for (final JsonScenario scenario in SharedScenarioReader.readScenarios(
    'sync/resolution',
  )) {
    test(scenario.getString('description'), () async {
      for (final JsonScenario entityState in scenario.getObjectList(
        'initialState',
      )) {
        await fixture.operationApplier.apply(createInitialEntity(entityState));
      }
      for (final JsonScenario operation in scenario.getObjectList(
        'operations',
      )) {
        await fixture.operationApplier.apply(createOperation(operation));
      }

      int expectedItemCount = 0;
      for (final JsonScenario expectedEntity in scenario.getObjectList(
        'expectedState',
      )) {
        await expectEntityState(expectedEntity);
        if (expectedEntity.getString('entityType') == 'Item' &&
            expectedEntity.getObjectsByName('fields').isNotEmpty) {
          expectedItemCount++;
        }
      }
      expect(await fixture.findItems(), hasLength(expectedItemCount));
    });
  }
}
