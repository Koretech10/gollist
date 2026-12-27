import 'dart:math';

import 'package:gollist/domain/core/repository/transaction_runner.dart';
import 'package:gollist/domain/core/util/clock.dart';
import 'package:gollist/domain/sync/exception/catch_up_failed_exception.dart';
import 'package:gollist/domain/sync/exception/outdated_application_exception.dart';
import 'package:gollist/domain/sync/exception/unknown_sync_entity_type_exception.dart';
import 'package:gollist/domain/sync/exception/unknown_sync_field_exception.dart';
import 'package:gollist/domain/sync/factory/hlc_factory.dart';
import 'package:gollist/domain/sync/repository/device_id_repository.dart';
import 'package:gollist/domain/sync/repository/last_hlc_repository.dart';
import 'package:gollist/domain/sync/repository/last_server_sequence_repository.dart';
import 'package:gollist/domain/sync/service/operation_applier.dart';
import 'package:gollist/domain/sync/service/operation_transport.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/domain/sync/value_object/operation_catch_up.dart';
import 'package:gollist/domain/sync/value_object/recorded_operation.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Applique à la base locale les opérations enregistrées par le serveur
/// depuis la dernière que l’appareil a reçue, dans leur ordre : par
/// rattrapage du journal, ou au fil de leur publication.
///
/// Les opérations de l’appareil reviennent avec les autres : les règles de
/// résolution les laissent alors sans effet.
class OperationReceiver {
  OperationReceiver({
    required this._transactionRunner,
    required this._operationTransport,
    required this._operationApplier,
    required this._deviceIdRepository,
    required this._lastHlcRepository,
    required this._lastServerSequenceRepository,
    required this._clock,
  });

  /// Une action de l’utilisateur attend la fin de la transaction en cours :
  /// un long rattrapage s’enregistre donc par petits lots.
  static const int maxTransactionSize = 100;

  final TransactionRunner _transactionRunner;
  final OperationTransport _operationTransport;
  final OperationApplier _operationApplier;
  final DeviceIdRepository _deviceIdRepository;
  final LastHlcRepository _lastHlcRepository;
  final LastServerSequenceRepository _lastServerSequenceRepository;
  final Clock _clock;

  /// Se termine quand l’appareil a tout reçu, ou lève l’exception du
  /// transport à la première erreur. Un type ou un champ inconnu vient d’un
  /// serveur plus récent : OutdatedApplicationException arrête alors la
  /// lecture du journal, sans rien sauter. À ne pas lancer en même temps
  /// qu’une autre réception.
  Future<void> catchUp(Session session) async {
    bool hasMore = true;
    while (hasMore) {
      final int lastServerSequence = await _lastServerSequenceRepository
          .findLastServerSequence();
      final OperationCatchUp operationCatchUp = await _operationTransport
          .catchUp(session: session, lastKnownSequence: lastServerSequence);
      final List<RecordedOperation> recordedOperations =
          operationCatchUp.operations;
      hasMore = operationCatchUp.hasMore;
      // Une page vide qui en annonce d’autres serait redemandée sans fin.
      if (recordedOperations.isEmpty && hasMore) {
        throw CatchUpFailedException.forMissingOperation(
          lastServerSequence + 1,
        );
      }
      final int? missingSequence = _findMissingSequence(
        recordedOperations,
        lastServerSequence,
      );
      if (missingSequence != null) {
        throw CatchUpFailedException.forMissingOperation(missingSequence);
      }

      await _applyAll(recordedOperations);
    }
  }

  /// Applique un lot que le serveur vient de publier. Celles que l’appareil
  /// connaît déjà sont ignorées.
  ///
  /// Renvoie faux, sans rien appliquer, s’il manque une opération avant ou
  /// dans le lot : seul un rattrapage peut alors l’apporter. Un contenu
  /// inconnu a le même effet que dans [catchUp]. À ne pas lancer en même
  /// temps qu’une autre réception.
  Future<bool> receivePublished(
    List<RecordedOperation> publishedOperations,
  ) async {
    final int lastServerSequence = await _lastServerSequenceRepository
        .findLastServerSequence();
    final List<RecordedOperation> newOperations = <RecordedOperation>[
      for (final RecordedOperation publishedOperation in publishedOperations)
        if (publishedOperation.serverSequence > lastServerSequence)
          publishedOperation,
    ];
    if (_findMissingSequence(newOperations, lastServerSequence) != null) {
      return false;
    }

    await _applyAll(newOperations);

    return true;
  }

  /// Les numéros se suivent sans trou : appliquer la suite d’une opération
  /// manquante la perdrait pour toujours. Renvoie le premier numéro qui
  /// manque.
  int? _findMissingSequence(
    List<RecordedOperation> recordedOperations,
    int lastServerSequence,
  ) {
    int expectedSequence = lastServerSequence + 1;
    for (final RecordedOperation recordedOperation in recordedOperations) {
      if (recordedOperation.serverSequence != expectedSequence) {
        return expectedSequence;
      }
      expectedSequence++;
    }

    return null;
  }

  Future<void> _applyAll(List<RecordedOperation> recordedOperations) async {
    for (
      int start = 0;
      start < recordedOperations.length;
      start += maxTransactionSize
    ) {
      final int end = min(
        start + maxTransactionSize,
        recordedOperations.length,
      );
      try {
        await _applyBatch(recordedOperations.sublist(start, end));
      } on UnknownSyncEntityTypeException catch (exception) {
        throw OutdatedApplicationException.forUnknownContent(exception.message);
      } on UnknownSyncFieldException catch (exception) {
        throw OutdatedApplicationException.forUnknownContent(exception.message);
      }
    }
  }

  Future<void> _applyBatch(List<RecordedOperation> recordedOperations) async {
    await _transactionRunner.run(() async {
      Hlc latestHlc = recordedOperations.first.operation.hlc;
      for (final RecordedOperation recordedOperation in recordedOperations) {
        await _operationApplier.apply(recordedOperation.operation);
        if (recordedOperation.operation.hlc.compareTo(latestHlc) > 0) {
          latestHlc = recordedOperation.operation.hlc;
        }
      }

      await _advanceLastHlc(latestHlc);
      await _lastServerSequenceRepository.saveLastServerSequence(
        recordedOperations.last.serverSequence,
      );
    });
  }

  /// Les prochaines modifications de l’appareil doivent être plus récentes
  /// que tout ce qu’il a reçu : le plus récent HLC du lot suffit.
  Future<void> _advanceLastHlc(Hlc receivedHlc) async {
    // Lu avant tout : c’est lui qui crée la ligne où s’enregistre la suite.
    final String deviceId = await _deviceIdRepository.findOrCreateDeviceId();
    final Hlc? lastHlc = await _lastHlcRepository.findLastHlc();
    // Notamment ses propres opérations, qui reviennent du serveur.
    if (lastHlc != null && lastHlc.compareTo(receivedHlc) >= 0) {
      return;
    }

    final HlcFactory hlcFactory = HlcFactory(clock: _clock, deviceId: deviceId);
    await _lastHlcRepository.saveLastHlc(
      hlcFactory.receive(lastHlc: lastHlc, remoteHlc: receivedHlc),
    );
  }
}
