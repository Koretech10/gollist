import 'package:gollist/domain/sync/value_object/operation.dart';

/// Une opération du journal du serveur, avec le numéro de séquence qu’il lui
/// a donné.
class RecordedOperation {
  const RecordedOperation({
    required this.operation,
    required this.serverSequence,
  });

  final Operation operation;
  final int serverSequence;
}
