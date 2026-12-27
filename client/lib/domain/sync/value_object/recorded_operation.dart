import 'package:gollist/domain/sync/exception/invalid_operation_exception.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';

/// Une opération du journal du serveur, avec le numéro de séquence qu’il lui
/// a donné.
class RecordedOperation {
  const RecordedOperation({
    required this.operation,
    required this.serverSequence,
  });

  /// Lit le format du rattrapage, qui est aussi celui des messages publiés.
  ///
  /// Lève les exceptions de [Operation.fromJson], dont
  /// [InvalidOperationException] quand il manque le numéro de séquence.
  factory RecordedOperation.fromJson(Map<String, Object?> operationJson) {
    final Object? serverSequence = operationJson['serverSequence'];
    if (serverSequence is! int) {
      throw InvalidOperationException.forOperationId(operationJson['id']);
    }

    return RecordedOperation(
      operation: Operation.fromJson(operationJson),
      serverSequence: serverSequence,
    );
  }

  final Operation operation;
  final int serverSequence;
}
