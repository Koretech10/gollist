import 'dart:async';

import 'package:gollist/domain/sync/exception/outdated_application_exception.dart';
import 'package:gollist/domain/sync/exception/subscription_failed_exception.dart';
import 'package:gollist/domain/sync/service/operation_subscriber.dart';
import 'package:gollist/domain/sync/value_object/recorded_operation.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Garde l’appareil abonné au temps réel entre [open] et [close] : se
/// réabonne après chaque coupure, dont celle du hub à l’expiration du jeton
/// d’abonnement, toutes les 10 minutes.
class OperationSubscriptionKeeper {
  OperationSubscriptionKeeper({
    required this._session,
    required this._operationSubscriber,
    required this._onSubscribed,
    required this._onPublished,
    required this._onSessionRefused,
    required this._onApplicationOutdated,
  });

  /// Après une coupure. Pas aussitôt : un hub qui accepte puis coupe serait
  /// rappelé sans fin.
  static const Duration renewalDelay = Duration(seconds: 1);

  /// Après un abonnement qui a échoué.
  static const Duration retryDelay = Duration(seconds: 15);

  final Session _session;
  final OperationSubscriber _operationSubscriber;

  /// À chaque abonnement, premier compris : ce qui a été enregistré avant
  /// lui ne sera pas publié.
  final void Function() _onSubscribed;
  final void Function(List<RecordedOperation>) _onPublished;
  final void Function() _onSessionRefused;
  final void Function() _onApplicationOutdated;

  bool _isOpen = false;

  /// Numéro de la dernière tentative : une plus ancienne, encore en attente
  /// d’une réponse, est abandonnée quand elle aboutit.
  int _attemptNumber = 0;
  StreamSubscription<List<RecordedOperation>>? _subscription;
  Timer? _attemptTimer;

  void open() {
    if (!_isOpen) {
      _isOpen = true;
      unawaited(_subscribe());
    }
  }

  void close() {
    _isOpen = false;
    _attemptNumber++;
    _attemptTimer?.cancel();
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  Future<void> _subscribe() async {
    _attemptNumber++;
    final int attemptNumber = _attemptNumber;

    try {
      final Stream<List<RecordedOperation>> publishedBatches =
          await _operationSubscriber.subscribe(_session);
      if (attemptNumber != _attemptNumber) {
        // Fermé entre-temps : l’annulation ferme la connexion.
        unawaited(publishedBatches.listen(null).cancel());
        return;
      }

      _subscription = publishedBatches.listen(
        _onPublished,
        onError: (Object _) => _renew(),
        onDone: _renew,
      );
      _onSubscribed();
    } on SubscriptionFailedException {
      if (attemptNumber == _attemptNumber) {
        _scheduleAttempt(retryDelay);
      }
    } on SessionRefusedException {
      if (attemptNumber == _attemptNumber) {
        _onSessionRefused();
      }
    } on OutdatedApplicationException {
      if (attemptNumber == _attemptNumber) {
        _onApplicationOutdated();
      }
    }
  }

  /// Une erreur, comme un message illisible, ne termine pas forcément le
  /// flux : la connexion est toujours fermée avant d’en ouvrir une autre.
  void _renew() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _scheduleAttempt(renewalDelay);
  }

  void _scheduleAttempt(Duration delay) {
    _attemptTimer = Timer(delay, () => unawaited(_subscribe()));
  }
}
