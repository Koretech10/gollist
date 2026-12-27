import 'package:gollist/domain/sync/value_object/operation.dart';

/// Garde les suppressions d’entités que l’appareil ne connaît pas.
abstract interface class OrphanTombstoneRepository {
  Future<bool> hasTombstone(String entityId);

  /// Pose la pierre tombale que porte une suppression.
  Future<void> add(Operation operation);
}
