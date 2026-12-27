import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/sync/value_object/synced_entity_state.dart';

/// Lit et écrit un type d’entité synchronisée dans la base locale.
///
/// Les écritures appliquent l’opération sans condition : c’est à l’appelant
/// de vérifier qu’elle s’applique et d’ouvrir la transaction.
abstract interface class SyncedEntityRepository {
  /// Type de l’entité dans le protocole.
  String getEntityType();

  /// `null` pour une entité inconnue ; une entité supprimée est renvoyée.
  Future<SyncedEntityState?> findState(String entityId);

  /// Faux si l’opération rattache l’entité à une liste ou à une catégorie
  /// que l’appareil ne connaît pas : le serveur, qui la refuse aussi, l’a
  /// laissée sans effet (CLAUDE.md §7).
  Future<bool> canAttach(Operation operation);

  Future<void> create(Operation operation);

  Future<void> writeField(Operation operation);

  /// Pose la pierre tombale, sans effacer la ligne.
  Future<void> delete(Operation operation);
}
