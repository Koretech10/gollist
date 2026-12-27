import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/core/util/ulid.dart';
import 'package:gollist/domain/sync/repository/operation_queue_repository.dart';
import 'package:gollist/domain/sync/repository/synced_entity_repository.dart';
import 'package:gollist/domain/sync/service/local_writer.dart';
import 'package:gollist/domain/sync/service/operation_applier.dart';
import 'package:gollist/domain/sync/service/synced_entity_repository_locator.dart';
import 'package:gollist/repository/core/drift_transaction_runner.dart';
import 'package:gollist/repository/shopping_list/drift_category_repository.dart';
import 'package:gollist/repository/shopping_list/drift_item_repository.dart';
import 'package:gollist/repository/shopping_list/drift_shopping_list_repository.dart';
import 'package:gollist/repository/sync/drift_device_id_repository.dart';
import 'package:gollist/repository/sync/drift_last_hlc_repository.dart';
import 'package:gollist/repository/sync/drift_operation_queue_repository.dart';
import 'package:gollist/repository/sync/drift_orphan_tombstone_repository.dart';

import 'fixed_clock.dart';

/// Un LocalWriter et un OperationApplier des tests, avec leurs vrais
/// repositories sur une base en
/// mémoire, une horloge fixe et des ULID déterministes.
class LocalWriterFixture {
  /// [randomSeed] distingue deux appareils : leurs ULID en dépendent.
  LocalWriterFixture({int randomSeed = 1}) : _random = Random(randomSeed) {
    localWriter = createLocalWriter(DriftOperationQueueRepository(database));
  }

  static const int initialMilliseconds = 1734567890123;

  final GollistDatabase database = GollistDatabase(NativeDatabase.memory());
  final FixedClock clock = FixedClock(
    DateTime.fromMillisecondsSinceEpoch(initialMilliseconds, isUtc: true),
  );
  final Random _random;

  // Construits à partir des autres propriétés, donc après elles.
  late final SyncedEntityRepositoryLocator entityRepositoryLocator =
      SyncedEntityRepositoryLocator(<SyncedEntityRepository>[
        DriftShoppingListRepository(database),
        DriftCategoryRepository(database),
        DriftItemRepository(database),
      ]);
  late final OperationApplier operationApplier = OperationApplier(
    entityRepositoryLocator: entityRepositoryLocator,
    orphanTombstoneRepository: DriftOrphanTombstoneRepository(database),
  );
  late final LocalWriter localWriter;

  LocalWriter createLocalWriter(
    OperationQueueRepository operationQueueRepository,
  ) {
    final Ulid ulid = Ulid(clock: clock, random: _random);

    return LocalWriter(
      transactionRunner: DriftTransactionRunner(database),
      entityRepositoryLocator: entityRepositoryLocator,
      operationQueueRepository: operationQueueRepository,
      deviceIdRepository: DriftDeviceIdRepository(
        database: database,
        ulid: ulid,
      ),
      lastHlcRepository: DriftLastHlcRepository(database),
      clock: clock,
      ulid: ulid,
    );
  }

  Future<List<Item>> findItems() async {
    return database.select(database.itemTable).get();
  }

  /// Dans l’ordre d’envoi, celui des HLC.
  Future<List<QueuedOperation>> findQueuedOperations() async {
    return (database.select(database.operationQueueTable)
          ..orderBy(<OrderClauseGenerator<$OperationQueueTableTable>>[
            ($OperationQueueTableTable table) => OrderingTerm.asc(table.hlc),
          ]))
        .get();
  }

  Future<void> close() async {
    await database.close();
  }
}
