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
}
