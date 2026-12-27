import 'dart:math';

import 'package:drift/drift.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/core/util/ulid.dart';
import 'package:gollist/domain/sync/service/operation_queue_sender.dart';
import 'package:gollist/domain/sync/service/operation_receiver.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/repository/core/drift_transaction_runner.dart';
import 'package:gollist/repository/sync/drift_device_id_repository.dart';
import 'package:gollist/repository/sync/drift_last_hlc_repository.dart';
import 'package:gollist/repository/sync/drift_last_server_sequence_repository.dart';
import 'package:gollist/repository/sync/drift_operation_queue_repository.dart';

import 'fake_operation_server.dart';
import 'local_writer_fixture.dart';

/// Un appareil complet des tests : sa base en mémoire, son horloge et ses
/// échanges avec un serveur factice partagé.
class SyncedDeviceFixture {
  /// [deviceNumber] distingue les appareils d’un même test.
  SyncedDeviceFixture({
    required int deviceNumber,
    required this.userId,
    required FakeOperationServer server,
  }) : local = LocalWriterFixture(randomSeed: deviceNumber) {
    // Une base par appareil, chacune avec sa connexion : voulu.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final GollistDatabase database = local.database;
    lastServerSequenceRepository = DriftLastServerSequenceRepository(database);
    _operationQueueSender = OperationQueueSender(
      operationQueueRepository: DriftOperationQueueRepository(database),
      operationTransport: server,
    );
    _operationReceiver = OperationReceiver(
      transactionRunner: DriftTransactionRunner(database),
      operationTransport: server,
      operationApplier: local.operationApplier,
      deviceIdRepository: DriftDeviceIdRepository(
        database: database,
        ulid: Ulid(clock: local.clock, random: Random(deviceNumber)),
      ),
      lastHlcRepository: DriftLastHlcRepository(database),
      lastServerSequenceRepository: lastServerSequenceRepository,
      clock: local.clock,
    );
  }

  final LocalWriterFixture local;
  final String userId;

  late final DriftLastServerSequenceRepository lastServerSequenceRepository;
  late final OperationQueueSender _operationQueueSender;
  late final OperationReceiver _operationReceiver;

  Session getSession() {
    return Session(
      instanceUrl: Uri.parse('https://gollist.exemple.fr'),
      token: 'jeton',
      userId: userId,
      userName: 'Marie',
    );
  }

  Future<void> send() async {
    await _operationQueueSender.send(getSession());
  }

  Future<void> catchUp() async {
    await _operationReceiver.catchUp(getSession());
  }

  /// Comme à la reconnexion : la file d’abord, le rattrapage ensuite.
  Future<void> synchronize() async {
    await send();
    await catchUp();
  }

  Future<void> create(
    String entityType,
    String entityId,
    Map<String, Object?> createdValue,
  ) async {
    await local.localWriter.create(
      entityType: entityType,
      entityId: entityId,
      createdValue: createdValue,
      authorId: userId,
    );
  }

  Future<void> updateItem(String itemId, String field, Object value) async {
    await local.localWriter.updateField(
      entityType: 'Item',
      entityId: itemId,
      field: field,
      fieldValue: value,
      authorId: userId,
    );
  }

  Future<void> deleteItem(String itemId) async {
    await local.localWriter.delete(
      entityType: 'Item',
      entityId: itemId,
      authorId: userId,
    );
  }

  /// Les articles que l’utilisateur voit, dans un ordre stable.
  Future<List<Item>> findVisibleItems() async {
    final List<Item> visibleItems = <Item>[
      for (final Item item in await local.findItems())
        if (item.deletedAt == null) item,
    ];
    visibleItems.sort((Item first, Item second) {
      return first.id.compareTo(second.id);
    });

    return visibleItems;
  }

  Future<void> close() async {
    await local.close();
  }
}
