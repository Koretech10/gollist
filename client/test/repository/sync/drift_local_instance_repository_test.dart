import 'dart:math';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/core/util/ulid.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/repository/sync/drift_device_id_repository.dart';
import 'package:gollist/repository/sync/drift_local_instance_repository.dart';
import 'package:gollist/repository/sync/drift_operation_queue_repository.dart';
import 'package:gollist/repository/sync/drift_orphan_tombstone_repository.dart';
import 'package:gollist/repository/user/drift_household_member_repository.dart';

import '../../helpers/local_writer_fixture.dart';

void main() {
  const String authorId = '01JFZ9A0000000000000000001';
  const String shoppingListId = '01JFZ9A0000000000000000002';
  const String categoryId = '01JFZ9A0000000000000000003';
  const String itemId = '01JFZ9A0000000000000000004';
  final Uri instanceUrl = Uri.parse('https://gollist.exemple.fr');

  late LocalWriterFixture fixture;
  late DriftLocalInstanceRepository localInstanceRepository;

  setUp(() {
    fixture = LocalWriterFixture();
    localInstanceRepository = DriftLocalInstanceRepository(
      database: fixture.database,
      deviceIdRepository: DriftDeviceIdRepository(
        database: fixture.database,
        ulid: Ulid(clock: fixture.clock, random: Random(2)),
      ),
    );
  });

  tearDown(() async {
    await fixture.close();
  });

  Future<void> fillDatabase() async {
    await fixture.localWriter.create(
      entityType: 'ShoppingList',
      entityId: shoppingListId,
      createdValue: <String, Object>{
        'name': 'Courses',
        'isArchived': false,
        'position': 'V',
      },
      authorId: authorId,
    );
    await fixture.localWriter.create(
      entityType: 'Category',
      entityId: categoryId,
      createdValue: <String, Object>{
        'shoppingList': shoppingListId,
        'name': 'Sans catégorie',
        'position': 'V',
        'isDefault': true,
      },
      authorId: authorId,
    );
    await fixture.localWriter.create(
      entityType: 'Item',
      entityId: itemId,
      createdValue: <String, Object>{
        'shoppingList': shoppingListId,
        'category': categoryId,
        'label': 'lait',
        'isChecked': false,
        'position': 'V',
      },
      authorId: authorId,
    );
    await DriftOrphanTombstoneRepository(fixture.database).add(
      Operation(
        id: '01JFZ9E0000000000000000001',
        actionId: '01JFZ9F0000000000000000001',
        authorId: authorId,
        kind: OperationKind.delete,
        entityType: 'Item',
        entityId: '01JFZ9A0000000000000000005',
        field: null,
        value: null,
        hlc: Hlc.fromString('1734567890123-0000-$authorId'),
        previousHlc: null,
      ),
    );
    await DriftHouseholdMemberRepository(fixture.database).replaceAll(
      const <HouseholdMember>[HouseholdMember(id: authorId, name: 'Marie')],
    );
  }

  Future<Map<String, int>> countRows() async {
    final Map<String, int> rowCounts = <String, int>{};
    for (final TableInfo<Table, Object?> table in fixture.database.allTables) {
      rowCounts[table.actualTableName] =
          (await fixture.database.select(table).get()).length;
    }

    return rowCounts;
  }

  test('ne connaît aucune instance avant la première connexion', () async {
    expect(await localInstanceRepository.findInstanceUrl(), isNull);

    await localInstanceRepository.eraseForInstance(instanceUrl);

    expect(await localInstanceRepository.findInstanceUrl(), instanceUrl);
  });

  test('efface toutes les tables et donne à l’appareil une nouvelle '
      'identité', () async {
    await fillDatabase();
    final DeviceState previousState = await fixture.database
        .select(fixture.database.deviceStateTable)
        .getSingle();
    // Une table oubliée ici ne prouverait rien.
    expect(await countRows(), isNot(containsValue(0)));

    await localInstanceRepository.eraseForInstance(instanceUrl);

    final Map<String, int> rowCounts = await countRows();
    expect(rowCounts.remove('device_state'), 1);
    expect(rowCounts.values, everyElement(0));
    final DeviceState newState = await fixture.database
        .select(fixture.database.deviceStateTable)
        .getSingle();
    expect(newState.deviceId, isNot(previousState.deviceId));
    expect(newState.lastHlc, isNull);
    expect(newState.lastServerSequence, 0);
  });

  test('compte les actions en attente, pas leurs opérations', () async {
    final DriftOperationQueueRepository operationQueueRepository =
        DriftOperationQueueRepository(fixture.database);
    expect(await operationQueueRepository.countActions(), 0);

    await fillDatabase();
    expect(await operationQueueRepository.countActions(), 3);

    await fixture.database
        .update(fixture.database.operationQueueTable)
        .write(
          const OperationQueueTableCompanion(
            actionId: Value<String>('même action'),
          ),
        );
    expect(await operationQueueRepository.countActions(), 1);
  });
}
