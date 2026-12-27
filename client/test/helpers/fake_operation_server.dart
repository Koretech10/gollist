import 'dart:math';

import 'package:gollist/domain/sync/exception/catch_up_failed_exception.dart';
import 'package:gollist/domain/sync/exception/full_resync_required_exception.dart';
import 'package:gollist/domain/sync/exception/outdated_application_exception.dart';
import 'package:gollist/domain/sync/exception/push_failed_exception.dart';
import 'package:gollist/domain/sync/service/operation_transport.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/sync/value_object/operation_catch_up.dart';
import 'package:gollist/domain/sync/value_object/recorded_operation.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Serveur factice : enregistre les opérations reçues, une seule fois
/// chacune, comme le vrai. Les tests le coupent avant ou après
/// l’enregistrement.
class FakeOperationServer implements OperationTransport {
  /// Journal du serveur, dans l’ordre d’arrivée.
  final List<Operation> recordedOperations = <Operation>[];

  /// Taille d’une page de rattrapage, celle du vrai serveur par défaut.
  int catchUpPageSize = 1000;

  int pushCount = 0;
  int catchUpCount = 0;
  bool isReachable = true;
  bool acceptsSession = true;

  /// Faux pour un serveur plus récent que l’application.
  bool acceptsProtocolVersion = true;

  /// Numéros des envois, à partir de 1, enregistrés sans que leur réponse
  /// arrive à l’appareil.
  Set<int> pushesWithLostResponse = <int>{};

  /// Numéros des rattrapages, à partir de 1, qui échouent.
  Set<int> failingCatchUps = <int>{};

  /// Numéros de séquence absents des rattrapages, par erreur.
  Set<int> skippedSequences = <int>{};

  @override
  Future<Set<String>> push({
    required Session session,
    required List<Operation> operations,
  }) async {
    pushCount++;
    if (!isReachable) {
      throw PushFailedException.forUnreachableInstance(session.instanceUrl);
    }
    if (!acceptsSession) {
      throw SessionRefusedException.forInstance(session.instanceUrl);
    }
    if (!acceptsProtocolVersion) {
      throw OutdatedApplicationException.forInstance(session.instanceUrl);
    }

    final Set<String> recordedOperationIds = <String>{
      for (final Operation operation in recordedOperations) operation.id,
    };
    final Set<String> confirmedOperationIds = <String>{};
    for (final Operation operation in operations) {
      if (recordedOperationIds.add(operation.id)) {
        recordedOperations.add(operation);
      }
      confirmedOperationIds.add(operation.id);
    }
    if (pushesWithLostResponse.contains(pushCount)) {
      throw PushFailedException.forUnreachableInstance(session.instanceUrl);
    }

    return confirmedOperationIds;
  }

  @override
  Future<OperationCatchUp> catchUp({
    required Session session,
    required int lastKnownSequence,
  }) async {
    catchUpCount++;
    if (!isReachable || failingCatchUps.contains(catchUpCount)) {
      throw CatchUpFailedException.forUnreachableInstance(session.instanceUrl);
    }
    if (!acceptsSession) {
      throw SessionRefusedException.forInstance(session.instanceUrl);
    }
    if (!acceptsProtocolVersion) {
      throw OutdatedApplicationException.forInstance(session.instanceUrl);
    }
    if (lastKnownSequence > recordedOperations.length) {
      throw FullResyncRequiredException.forLastKnownSequence(lastKnownSequence);
    }

    final int end = min(
      lastKnownSequence + catchUpPageSize,
      recordedOperations.length,
    );

    return OperationCatchUp(
      operations: <RecordedOperation>[
        for (int index = lastKnownSequence; index < end; index++)
          if (!skippedSequences.contains(index + 1))
            RecordedOperation(
              operation: recordedOperations[index],
              serverSequence: index + 1,
            ),
      ],
      hasMore: end < recordedOperations.length,
    );
  }
}
