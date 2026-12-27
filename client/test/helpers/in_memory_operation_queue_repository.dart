import 'dart:async';

import 'package:gollist/domain/sync/repository/operation_queue_repository.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';

/// File en mémoire pour les tests de l’interface, où une base drift
/// laisserait des minuteurs en cours.
class InMemoryOperationQueueRepository implements OperationQueueRepository {
  final List<Operation> queuedOperations = <Operation>[];
  final StreamController<void> _queueChanges =
      StreamController<void>.broadcast();

  @override
  Future<void> add(Operation operation) async {
    queuedOperations.add(operation);
    _queueChanges.add(null);
  }

  @override
  Future<List<Operation>> findOldestOperations({
    required String authorId,
    required int maxCount,
  }) async {
    return _findOperationsOf(authorId).take(maxCount).toList();
  }

  @override
  Stream<int> watchOperationCount(String authorId) async* {
    yield _findOperationsOf(authorId).length;
    await for (final void _ in _queueChanges.stream) {
      yield _findOperationsOf(authorId).length;
    }
  }

  @override
  Future<int> countActions() async {
    final Set<String> actionIds = <String>{
      for (final Operation operation in queuedOperations) operation.actionId,
    };

    return actionIds.length;
  }

  @override
  Future<void> remove(Set<String> operationIds) async {
    queuedOperations.removeWhere(
      (Operation operation) => operationIds.contains(operation.id),
    );
    _queueChanges.add(null);
  }

  List<Operation> _findOperationsOf(String authorId) {
    return queuedOperations
        .where((Operation operation) => operation.authorId == authorId)
        .toList();
  }
}
