import 'dart:async';

import 'package:gollist/domain/sync/service/operation_subscriber.dart';
import 'package:gollist/domain/sync/value_object/recorded_operation.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Hub factice : les tests décident quand il accepte un abonnement, publie
/// un lot ou coupe la connexion. Par défaut, il ne répond jamais.
class FakeOperationSubscriber implements OperationSubscriber {
  /// Une par abonnement demandé.
  final List<Completer<Stream<List<RecordedOperation>>>> _pendingAnswers =
      <Completer<Stream<List<RecordedOperation>>>>[];

  StreamController<List<RecordedOperation>> _connection =
      StreamController<List<RecordedOperation>>();

  /// Vrai pour accepter aussitôt chaque abonnement.
  bool isReachable = false;

  /// Levée à chaque abonnement, tant qu’elle est renseignée.
  Exception? failure;

  int getSubscriptionCount() {
    return _pendingAnswers.length;
  }

  /// Vrai si l’appareil écoute la dernière connexion ouverte.
  bool isConnected() {
    return _connection.hasListener;
  }

  @override
  Future<Stream<List<RecordedOperation>>> subscribe(Session session) {
    final Completer<Stream<List<RecordedOperation>>> pendingAnswer =
        Completer<Stream<List<RecordedOperation>>>();
    _pendingAnswers.add(pendingAnswer);

    final Exception? currentFailure = failure;
    if (currentFailure != null) {
      pendingAnswer.completeError(currentFailure);
    } else if (isReachable) {
      acceptLastSubscription();
    }

    return pendingAnswer.future;
  }

  void acceptLastSubscription() {
    _connection = StreamController<List<RecordedOperation>>();
    _pendingAnswers.last.complete(_connection.stream);
  }

  void publish(List<RecordedOperation> recordedOperations) {
    _connection.add(recordedOperations);
  }

  void cutConnection() {
    unawaited(_connection.close());
  }

  void failConnection(Exception error) {
    _connection.addError(error);
  }
}
