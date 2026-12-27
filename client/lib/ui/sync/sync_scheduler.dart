import 'dart:async';

import 'package:gollist/domain/sync/exception/catch_up_failed_exception.dart';
import 'package:gollist/domain/sync/exception/full_resync_required_exception.dart';
import 'package:gollist/domain/sync/exception/push_failed_exception.dart';
import 'package:gollist/domain/sync/exception/unknown_sync_entity_type_exception.dart';
import 'package:gollist/domain/sync/exception/unknown_sync_field_exception.dart';
import 'package:gollist/domain/sync/repository/operation_queue_repository.dart';
import 'package:gollist/domain/sync/service/operation_queue_sender.dart';
import 'package:gollist/domain/sync/service/operation_receiver.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Décide quand synchroniser une session : à l’ouverture, dès qu’une
/// opération attend dans la file, au retour au premier plan, puis à
/// intervalle fixe tant que l’instance ne répond pas.
///
/// Le retour du réseau n’est pas détecté mais constaté : une tentative
/// réussit. Un réseau actif ne dit de toute façon pas si l’instance répond.
class SyncScheduler {
  SyncScheduler({
    required this._session,
    required this._operationQueueRepository,
    required this._operationQueueSender,
    required this._operationReceiver,
    required this._onSessionRefused,
  });

  static const Duration retryDelay = Duration(seconds: 15);

  final Session _session;
  final OperationQueueRepository _operationQueueRepository;
  final OperationQueueSender _operationQueueSender;
  final OperationReceiver _operationReceiver;
  final void Function() _onSessionRefused;

  StreamSubscription<int>? _operationCountSubscription;
  Timer? _retryTimer;
  bool _isSynchronizing = false;
  bool _isSynchronizationRequested = false;
  bool _isInBackground = false;
  bool _isStopped = false;

  void start() {
    bool isOpening = true;
    // Le nombre d’opérations est émis tout de suite. À l’ouverture, même une
    // file vide lance la synchronisation, pour recevoir celles des autres.
    _operationCountSubscription = _operationQueueRepository
        .watchOperationCount(_session.userId)
        .listen((int operationCount) {
          if (operationCount > 0 || isOpening) {
            isOpening = false;
            unawaited(_synchronize());
          }
        });
  }

  /// Au premier plan, la synchronisation est relancée tout de suite.
  void resume() {
    _isInBackground = false;
    unawaited(_synchronize());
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

  Future<void> _synchronize() async {
    if (_isStopped) {
      return;
    }
    // Une opération ajoutée pendant une synchronisation peut arriver après
    // sa dernière lecture de la file : une autre suit.
    if (_isSynchronizing) {
      _isSynchronizationRequested = true;
      return;
    }

    _isSynchronizing = true;
    _retryTimer?.cancel();
    try {
      bool hasSucceeded;
      do {
        _isSynchronizationRequested = false;
        hasSucceeded = await _exchangeOperations();
      } while (hasSucceeded && _isSynchronizationRequested && !_isStopped);

      if (!hasSucceeded) {
        _scheduleRetry();
      }
    } on SessionRefusedException {
      // Une nouvelle session crée un nouvel objet : celui-ci a fini.
      if (!_isStopped) {
        stop();
        _onSessionRefused();
      }
    } finally {
      _isSynchronizing = false;
    }
  }

  /// La file d’abord, le rattrapage ensuite. Un envoi refusé n’empêche pas
  /// de recevoir les opérations des autres.
  ///
  /// Renvoie faux si une nouvelle tentative peut réussir.
  Future<bool> _exchangeOperations() async {
    final bool hasSent = await _send();
    if (_isStopped) {
      return true;
    }
    final bool hasReceived = await _receive();

    return hasSent && hasReceived;
  }

  Future<bool> _send() async {
    try {
      await _operationQueueSender.send(_session);
    } on PushFailedException {
      return false;
    }

    return true;
  }

  Future<bool> _receive() async {
    try {
      await _operationReceiver.catchUp(_session);
    } on CatchUpFailedException {
      return false;
    } on FullResyncRequiredException {
      // Réessayer n’y changerait rien : il faut un instantané du serveur.
    } on UnknownSyncEntityTypeException {
      // Le serveur est plus récent que l’application : la suite du journal
      // attend sa mise à jour, sans rien sauter.
    } on UnknownSyncFieldException {
      // Même cas, pour un champ.
    }

    return true;
  }

  void _scheduleRetry() {
    if (_isStopped || _isInBackground) {
      return;
    }

    _retryTimer = Timer(retryDelay, () => unawaited(_synchronize()));
  }
}
