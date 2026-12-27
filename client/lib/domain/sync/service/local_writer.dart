import 'package:gollist/domain/core/repository/transaction_runner.dart';
import 'package:gollist/domain/core/util/clock.dart';
import 'package:gollist/domain/core/util/ulid.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/exception/unwritable_entity_exception.dart';
import 'package:gollist/domain/sync/factory/hlc_factory.dart';
import 'package:gollist/domain/sync/repository/device_id_repository.dart';
import 'package:gollist/domain/sync/repository/last_hlc_repository.dart';
import 'package:gollist/domain/sync/repository/operation_queue_repository.dart';
import 'package:gollist/domain/sync/repository/synced_entity_repository.dart';
import 'package:gollist/domain/sync/service/synced_entity_repository_locator.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/sync/value_object/synced_entity_state.dart';

/// Enregistre les actions de l’utilisateur : seul chemin d’écriture des
/// handlers vers les entités synchronisées (docs/normes/client.md §5).
///
/// L’état local, l’opération mise en file et le dernier HLC de l’appareil
/// s’écrivent dans une même transaction : une écriture interrompue ne laisse
/// ni état sans opération, ni opération sans état.
class LocalWriter {
  LocalWriter({
    required this._transactionRunner,
    required this._entityRepositoryLocator,
    required this._operationQueueRepository,
    required this._deviceIdRepository,
    required this._lastHlcRepository,
    required this._clock,
    required this._ulid,
  });

  final TransactionRunner _transactionRunner;
  final SyncedEntityRepositoryLocator _entityRepositoryLocator;
  final OperationQueueRepository _operationQueueRepository;
  final DeviceIdRepository _deviceIdRepository;
  final LastHlcRepository _lastHlcRepository;
  final Clock _clock;
  final Ulid _ulid;

  /// [createdValue] porte l’entité complète, avec les noms du protocole.
  /// [actionId] est commun aux opérations d’une même action de l’utilisateur ;
  /// sans lui, la création est une action à elle seule.
  ///
  /// Lève [UnwritableEntityException] si l’entité existe déjà ou a été
  /// supprimée.
  Future<void> create({
    required String entityType,
    required String entityId,
    required Map<String, Object?> createdValue,
    required String authorId,
    String? actionId,
  }) async {
    final SyncedEntityRepository entityRepository = _entityRepositoryLocator
        .getRepository(entityType);

    await _transactionRunner.run(() async {
      final SyncedEntityState? currentState = await entityRepository.findState(
        entityId,
      );
      if (currentState != null) {
        if (currentState.isDeleted()) {
          throw UnwritableEntityException.forDeletedEntity(
            entityType,
            entityId,
          );
        }
        throw UnwritableEntityException.forExistingEntity(entityType, entityId);
      }

      final Operation operation = await _createOperation(
        kind: OperationKind.create,
        entityType: entityType,
        entityId: entityId,
        value: createdValue,
        authorId: authorId,
        actionId: actionId,
      );
      await entityRepository.create(operation);
      await _operationQueueRepository.add(operation);
    });
  }

  /// N’enregistre rien si le champ a déjà cette valeur.
  ///
  /// Lève [UnwritableEntityException] si l’entité est inconnue ou supprimée.
  Future<void> updateField({
    required String entityType,
    required String entityId,
    required String field,
    required Object fieldValue,
    required String authorId,
  }) async {
    final SyncedEntityRepository entityRepository = _entityRepositoryLocator
        .getRepository(entityType);

    await _transactionRunner.run(() async {
      final SyncedEntityState currentState = await _getWritableState(
        entityRepository,
        entityId,
      );
      if (currentState.getFieldValue(field) == fieldValue) {
        return;
      }

      final Operation operation = await _createOperation(
        kind: OperationKind.update,
        entityType: entityType,
        entityId: entityId,
        field: field,
        value: fieldValue,
        previousHlc: currentState.getFieldHlc(field),
        authorId: authorId,
      );
      await entityRepository.writeField(operation);
      await _operationQueueRepository.add(operation);
    });
  }

  /// Lève [UnwritableEntityException] si l’entité est inconnue ou déjà
  /// supprimée.
  Future<void> delete({
    required String entityType,
    required String entityId,
    required String authorId,
  }) async {
    final SyncedEntityRepository entityRepository = _entityRepositoryLocator
        .getRepository(entityType);

    await _transactionRunner.run(() async {
      final SyncedEntityState currentState = await _getWritableState(
        entityRepository,
        entityId,
      );

      final Operation operation = await _createOperation(
        kind: OperationKind.delete,
        entityType: entityType,
        entityId: entityId,
        previousHlc: currentState.getLatestHlc(),
        authorId: authorId,
      );
      await entityRepository.delete(operation);
      await _operationQueueRepository.add(operation);
    });
  }

  Future<SyncedEntityState> _getWritableState(
    SyncedEntityRepository entityRepository,
    String entityId,
  ) async {
    final String entityType = entityRepository.getEntityType();
    final SyncedEntityState? currentState = await entityRepository.findState(
      entityId,
    );
    if (currentState == null) {
      throw UnwritableEntityException.forUnknownEntity(entityType, entityId);
    }
    if (currentState.isDeleted()) {
      throw UnwritableEntityException.forDeletedEntity(entityType, entityId);
    }

    return currentState;
  }

  /// Horodate l’opération et enregistre son HLC comme dernier HLC de
  /// l’appareil : à n’appeler que dans la transaction.
  Future<Operation> _createOperation({
    required OperationKind kind,
    required String entityType,
    required String entityId,
    required String authorId,
    String? field,
    Object? value,
    Hlc? previousHlc,
    String? actionId,
  }) async {
    final HlcFactory hlcFactory = HlcFactory(
      clock: _clock,
      deviceId: await _deviceIdRepository.findOrCreateDeviceId(),
    );
    final Hlc hlc = hlcFactory.next(
      lastHlc: await _lastHlcRepository.findLastHlc(),
    );
    await _lastHlcRepository.saveLastHlc(hlc);

    return Operation(
      id: _ulid.generate(),
      actionId: actionId ?? _ulid.generate(),
      authorId: authorId,
      kind: kind,
      entityType: entityType,
      entityId: entityId,
      field: field,
      value: value,
      hlc: hlc,
      previousHlc: previousHlc,
    );
  }
}
