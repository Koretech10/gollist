import 'package:gollist/domain/sync/repository/operation_queue_repository.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';

/// File des tests qui refuse toute opération, pour interrompre une écriture
/// une fois l’état local modifié.
class FailingOperationQueueRepository implements OperationQueueRepository {
  @override
  Future<void> add(Operation operation) async {
    throw StateError('Écriture interrompue.');
  }
}
