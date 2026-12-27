import 'package:gollist/domain/sync/exception/unknown_sync_entity_type_exception.dart';
import 'package:gollist/domain/sync/repository/synced_entity_repository.dart';

/// Trouve le repository d’un type d’entité du protocole. Les types qu’il
/// connaît forment la liste blanche des entités synchronisées.
class SyncedEntityRepositoryLocator {
  SyncedEntityRepositoryLocator(this._entityRepositories);

  final List<SyncedEntityRepository> _entityRepositories;

  /// Lève [UnknownSyncEntityTypeException] pour un type hors de la liste
  /// blanche.
  SyncedEntityRepository getRepository(String entityType) {
    for (final SyncedEntityRepository entityRepository in _entityRepositories) {
      if (entityRepository.getEntityType() == entityType) {
        return entityRepository;
      }
    }

    throw UnknownSyncEntityTypeException.forEntityType(entityType);
  }
}
