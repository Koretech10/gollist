import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/repository/operation_queue_repository.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';

class DriftOperationQueueRepository implements OperationQueueRepository {
  DriftOperationQueueRepository(this._database);

  final GollistDatabase _database;

  @override
  Future<void> add(Operation operation) async {
    final Object? operationValue = operation.value;
    String? encodedValue;
    if (operationValue != null) {
      encodedValue = jsonEncode(operationValue);
    }

    await _database
        .into(_database.operationQueueTable)
        .insert(
          OperationQueueTableCompanion.insert(
            id: operation.id,
            actionId: operation.actionId,
            authorId: operation.authorId,
            kind: operation.kind,
            entityType: operation.entityType,
            entityId: operation.entityId,
            field: Value<String?>(operation.field),
            value: Value<String?>(encodedValue),
            hlc: operation.hlc,
            previousHlc: Value<Hlc?>(operation.previousHlc),
          ),
        );
  }

  @override
  Future<List<Operation>> findOldestOperations({
    required String authorId,
    required int maxCount,
  }) async {
    final List<QueuedOperation> queuedOperations =
        await (_database.select(_database.operationQueueTable)
              ..where(
                ($OperationQueueTableTable table) =>
                    table.authorId.equals(authorId),
              )
              ..orderBy(<OrderClauseGenerator<$OperationQueueTableTable>>[
                ($OperationQueueTableTable table) =>
                    OrderingTerm.asc(table.hlc),
              ])
              ..limit(maxCount))
            .get();

    return <Operation>[
      for (final QueuedOperation queuedOperation in queuedOperations)
        _createOperation(queuedOperation),
    ];
  }

  @override
  Stream<int> watchOperationCount(String authorId) {
    return _database.operationQueueTable
        .count(
          where: ($OperationQueueTableTable table) =>
              table.authorId.equals(authorId),
        )
        .watchSingle();
  }

  @override
  Future<int> countActions() async {
    final Expression<int> actionCount = _database.operationQueueTable.actionId
        .count(distinct: true);
    final TypedResult countRow = await (_database.selectOnly(
      _database.operationQueueTable,
    )..addColumns(<Expression<Object>>[actionCount])).getSingle();

    return countRow.read(actionCount) ?? 0;
  }

  @override
  Future<void> remove(Set<String> operationIds) async {
    await (_database.delete(_database.operationQueueTable)..where(
          ($OperationQueueTableTable table) => table.id.isIn(operationIds),
        ))
        .go();
  }

  Operation _createOperation(QueuedOperation queuedOperation) {
    final String? encodedValue = queuedOperation.value;
    Object? operationValue;
    if (encodedValue != null) {
      operationValue = jsonDecode(encodedValue);
    }

    return Operation(
      id: queuedOperation.id,
      actionId: queuedOperation.actionId,
      authorId: queuedOperation.authorId,
      kind: queuedOperation.kind,
      entityType: queuedOperation.entityType,
      entityId: queuedOperation.entityId,
      field: queuedOperation.field,
      value: operationValue,
      hlc: queuedOperation.hlc,
      previousHlc: queuedOperation.previousHlc,
    );
  }
}
