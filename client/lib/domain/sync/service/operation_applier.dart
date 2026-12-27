import 'package:gollist/domain/sync/enum/entity_resolution.dart';
import 'package:gollist/domain/sync/enum/entity_status.dart';
import 'package:gollist/domain/sync/enum/field_resolution.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/repository/orphan_tombstone_repository.dart';
import 'package:gollist/domain/sync/repository/synced_entity_repository.dart';
import 'package:gollist/domain/sync/service/synced_entity_repository_locator.dart';
import 'package:gollist/domain/sync/util/entity_resolver.dart';
import 'package:gollist/domain/sync/util/field_resolver.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/sync/value_object/synced_entity_state.dart';

/// Applique à la base locale une opération du journal du serveur, avec les
/// mêmes règles que lui (OperationApplier en PHP) : une opération qu’il a
/// refusée est donc refusée ici aussi.
///
/// L’état local contient déjà les opérations en attente. Les règles ne
/// dépendant que du HLC, appliquer une opération reçue sur cet état revient
/// à l’appliquer sur l’état confirmé puis à rejouer la file par-dessus : une
/// modification en attente plus récente reste, une plus ancienne prend la
/// valeur du serveur.
///
/// Seule différence, sans effet visible : une entité supprimée peut garder
/// sur deux appareils des valeurs ou un HLC de suppression différents.
///
/// À n’appeler que dans une transaction.
class OperationApplier {
  OperationApplier({
    required this._entityRepositoryLocator,
    required this._orphanTombstoneRepository,
  });

  static const EntityResolver _entityResolver = EntityResolver();
  static const FieldResolver _fieldResolver = FieldResolver();

  final SyncedEntityRepositoryLocator _entityRepositoryLocator;
  final OrphanTombstoneRepository _orphanTombstoneRepository;

  /// Lève UnknownSyncEntityTypeException ou UnknownSyncFieldException pour un
  /// type ou un champ hors de la liste blanche.
  Future<void> apply(Operation operation) async {
    final SyncedEntityRepository entityRepository = _entityRepositoryLocator
        .getRepository(operation.entityType);
    final SyncedEntityState? currentState = await entityRepository.findState(
      operation.entityId,
    );
    final EntityResolution entityResolution = _entityResolver.resolve(
      operationKind: operation.kind,
      entityStatus: await _getEntityStatus(operation.entityId, currentState),
    );
    if (entityResolution == EntityResolution.keepCurrent) {
      return;
    }

    switch (operation.kind) {
      case OperationKind.create:
        if (await entityRepository.canAttach(operation)) {
          await entityRepository.create(operation);
        }
      case OperationKind.update:
        await _applyUpdate(operation, currentState, entityRepository);
      case OperationKind.delete:
        if (currentState == null) {
          await _orphanTombstoneRepository.add(operation);
        } else {
          await entityRepository.delete(operation);
        }
    }
  }

  Future<EntityStatus> _getEntityStatus(
    String entityId,
    SyncedEntityState? currentState,
  ) async {
    if (currentState != null) {
      if (currentState.isDeleted()) {
        return EntityStatus.deleted;
      }
      return EntityStatus.alive;
    }

    if (await _orphanTombstoneRepository.hasTombstone(entityId)) {
      return EntityStatus.deleted;
    }

    return EntityStatus.absent;
  }

  Future<void> _applyUpdate(
    Operation operation,
    SyncedEntityState? currentState,
    SyncedEntityRepository entityRepository,
  ) async {
    final String? field = operation.field;
    if (currentState == null || field == null) {
      // Impossible : l’EntityResolver n’accepte qu’une entité connue, et
      // Operation.fromJson() une modification qui nomme son champ.
      throw StateError('Modification ${operation.id} inapplicable.');
    }

    final FieldResolution fieldResolution = _fieldResolver.resolve(
      currentHlc: currentState.getFieldHlc(field),
      incomingHlc: operation.hlc,
    );
    if (fieldResolution == FieldResolution.apply &&
        await entityRepository.canAttach(operation)) {
      await entityRepository.writeField(operation);
    }
  }
}
