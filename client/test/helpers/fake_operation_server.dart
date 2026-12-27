import 'package:gollist/domain/sync/exception/push_failed_exception.dart';
import 'package:gollist/domain/sync/service/operation_transport.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Serveur factice : enregistre les opérations reçues, une seule fois
/// chacune, comme le vrai. Les tests le coupent avant ou après
/// l’enregistrement.
class FakeOperationServer implements OperationTransport {
  /// Journal du serveur, dans l’ordre d’arrivée.
  final List<Operation> recordedOperations = <Operation>[];

  int pushCount = 0;
  bool isReachable = true;
  bool acceptsSession = true;

  /// Numéros des envois, à partir de 1, enregistrés sans que leur réponse
  /// arrive à l’appareil.
  Set<int> pushesWithLostResponse = <int>{};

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
}
