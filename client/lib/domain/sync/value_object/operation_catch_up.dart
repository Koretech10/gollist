import 'package:gollist/domain/sync/value_object/recorded_operation.dart';

/// Une page de rattrapage : les opérations qui suivent, dans le journal du
/// serveur, la dernière que l’appareil connaît.
class OperationCatchUp {
  const OperationCatchUp({required this.operations, required this.hasMore});

  /// Par numéro de séquence croissant.
  final List<RecordedOperation> operations;

  /// Vrai s’il reste des opérations après cette page.
  final bool hasMore;
}
