import 'package:gollist/domain/sync/repository/operation_queue_repository.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';

/// File des tests qui refuse toute opération, pour interrompre une écriture
/// une fois l’état local modifié.
class FailingOperationQueueRepository implements OperationQueueRepository {
  @override
  Future<void> add(Operation operation) async {
    throw StateError('Écriture interrompue.');
  }

  @override
  Future<List<Operation>> findOldestOperations({
    required String authorId,
    required int maxCount,
  }) async {
    return const <Operation>[];
  }

  @override
  Stream<int> watchOperationCount(String authorId) {
    return Stream<int>.value(0);
  }

  @override
  Future<void> remove(Set<String> operationIds) async {}

  @override
  Future<int> countActions() async {
    return 0;
  }
}
