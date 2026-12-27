import 'dart:async';

import 'package:gollist/domain/sync/exception/push_failed_exception.dart';
import 'package:gollist/domain/sync/repository/operation_queue_repository.dart';
import 'package:gollist/domain/sync/service/operation_queue_sender.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Décide quand envoyer la file d’une session : dès qu’une opération y
/// attend, puis à intervalle fixe tant que l’envoi échoue.
///
/// Le retour du réseau n’est pas détecté mais constaté : une tentative
/// réussit. Un réseau actif ne dit de toute façon pas si l’instance répond.
class OperationQueueScheduler {
  OperationQueueScheduler({
    required this._session,
    required this._operationQueueRepository,
    required this._operationQueueSender,
    required this._onSessionRefused,
  });

  static const Duration retryDelay = Duration(seconds: 15);

  final Session _session;
  final OperationQueueRepository _operationQueueRepository;
  final OperationQueueSender _operationQueueSender;
  final void Function() _onSessionRefused;

  StreamSubscription<int>? _operationCountSubscription;
  Timer? _retryTimer;
  bool _isSending = false;
  bool _isSendRequested = false;
  bool _isInBackground = false;
  bool _isStopped = false;

  /// Le nombre d’opérations est émis tout de suite : une file laissée par le
  /// lancement précédent part donc à l’ouverture.
  void start() {
    _operationCountSubscription = _operationQueueRepository
        .watchOperationCount(_session.userId)
        .listen((int operationCount) {
          if (operationCount > 0) {
            unawaited(_send());
          }
        });
  }

  /// Au premier plan, l’envoi est retenté tout de suite.
  void resume() {
    _isInBackground = false;
    unawaited(_send());
  }

  /// En arrière-plan, aucune tentative périodique : elle userait la batterie.
  void pause() {
    _isInBackground = true;
    _retryTimer?.cancel();
  }

  void stop() {
    _isStopped = true;
    _retryTimer?.cancel();
    unawaited(_operationCountSubscription?.cancel());
  }

  Future<void> _send() async {
    if (_isStopped) {
      return;
    }
    // Une opération ajoutée pendant un envoi peut arriver après sa dernière
    // lecture de la file : un autre envoi suit.
    if (_isSending) {
      _isSendRequested = true;
      return;
    }

    _isSending = true;
    _retryTimer?.cancel();
    try {
      do {
        _isSendRequested = false;
        await _operationQueueSender.send(_session);
      } while (_isSendRequested && !_isStopped);
    } on SessionRefusedException {
      // Une nouvelle session crée un nouvel objet : celui-ci a fini.
      if (!_isStopped) {
        stop();
        _onSessionRefused();
      }
    } on PushFailedException {
      _scheduleRetry();
    } finally {
      _isSending = false;
    }
  }

  void _scheduleRetry() {
    if (_isStopped || _isInBackground) {
      return;
    }

    _retryTimer = Timer(retryDelay, () => unawaited(_send()));
  }
}
