import 'dart:async';

import 'package:gollist/domain/sync/exception/catch_up_failed_exception.dart';
import 'package:gollist/domain/sync/exception/full_resync_required_exception.dart';
import 'package:gollist/domain/sync/exception/outdated_application_exception.dart';
import 'package:gollist/domain/sync/exception/push_failed_exception.dart';
import 'package:gollist/domain/sync/repository/operation_queue_repository.dart';
import 'package:gollist/domain/sync/service/operation_queue_sender.dart';
import 'package:gollist/domain/sync/service/operation_receiver.dart';
import 'package:gollist/domain/sync/service/operation_subscriber.dart';
import 'package:gollist/domain/sync/value_object/recorded_operation.dart';
import 'package:gollist/domain/user/exception/household_members_unavailable_exception.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/service/household_member_refresher.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/ui/sync/operation_subscription_keeper.dart';

/// Décide quand synchroniser une session : à l’ouverture, dès qu’une
/// opération attend dans la file, au retour au premier plan, à chaque
/// abonnement au temps réel, puis à intervalle fixe tant que l’instance ne
/// répond pas. Entre-temps, les opérations des autres arrivent par
/// l’abonnement.
///
/// Le retour du réseau n’est pas détecté mais constaté : une tentative
/// réussit. Un réseau actif ne dit de toute façon pas si l’instance répond.
class SyncScheduler {
  SyncScheduler({
    required this._session,
    required this._operationQueueRepository,
    required this._operationQueueSender,
    required this._operationReceiver,
    required OperationSubscriber operationSubscriber,
    required this._householdMemberRefresher,
    required this._onSessionRefused,
    required this._onApplicationOutdated,
  }) {
    _subscriptionKeeper = OperationSubscriptionKeeper(
      session: _session,
      operationSubscriber: operationSubscriber,
      onSubscribed: _handleSubscription,
      onPublished: _receivePublished,
      onSessionRefused: () => _stopFor(_onSessionRefused),
      onApplicationOutdated: () => _stopFor(_onApplicationOutdated),
    );
  }

  static const Duration retryDelay = Duration(seconds: 15);

  final Session _session;
  final OperationQueueRepository _operationQueueRepository;
  final OperationQueueSender _operationQueueSender;
  final OperationReceiver _operationReceiver;
  final HouseholdMemberRefresher _householdMemberRefresher;
  final void Function() _onSessionRefused;
  final void Function() _onApplicationOutdated;

  // late : ses fonctions de rappel sont des méthodes de cet objet.
  late final OperationSubscriptionKeeper _subscriptionKeeper;

  /// Lots publiés, pas encore appliqués, dans l’ordre d’arrivée.
  final List<List<RecordedOperation>> _publishedBatches =
      <List<RecordedOperation>>[];

  StreamSubscription<int>? _operationCountSubscription;
  Timer? _retryTimer;
  bool _isWorking = false;
  bool _isExchangeRequested = false;

  /// Vrai quand les membres du foyer doivent être relus : à l’ouverture, à
  /// chaque abonnement et après un échec.
  bool _isMemberRefreshDue = true;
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
    _subscriptionKeeper.open();
  }

  /// Au premier plan, la synchronisation est relancée tout de suite.
  void resume() {
    if (_isStopped) {
      return;
    }
    _isInBackground = false;
    unawaited(_synchronize());
    _subscriptionKeeper.open();
  }

  /// En arrière-plan, ni tentative périodique, ni connexion ouverte : elles
  /// useraient la batterie.
  void pause() {
    _isInBackground = true;
    _retryTimer?.cancel();
    _subscriptionKeeper.close();
  }

  void stop() {
    _isStopped = true;
    _retryTimer?.cancel();
    _subscriptionKeeper.close();
    unawaited(_operationCountSubscription?.cancel());
  }

  Future<void> _synchronize() async {
    _isExchangeRequested = true;
    await _work();
  }

  void _handleSubscription() {
    _isMemberRefreshDue = true;
    unawaited(_synchronize());
  }

  void _receivePublished(List<RecordedOperation> publishedBatch) {
    _publishedBatches.add(publishedBatch);
    unawaited(_work());
  }

  /// Traite tout ce qui est demandé, une chose à la fois : deux réceptions
  /// simultanées se fausseraient. Ce qui arrive entre-temps attend son tour,
  /// comme une opération ajoutée après la dernière lecture de la file.
  Future<void> _work() async {
    if (_isWorking) {
      return;
    }

    _isWorking = true;
    try {
      while (!_isStopped) {
        if (_isExchangeRequested) {
          _isExchangeRequested = false;
          _retryTimer?.cancel();
          if (!await _exchangeOperations()) {
            // La prochaine tentative vaut pour les demandes reçues depuis.
            _isExchangeRequested = false;
            _scheduleRetry();
          }
        } else if (_publishedBatches.isNotEmpty) {
          // Après l’échange : il a souvent déjà rapporté ces opérations.
          final bool hasReceivedAll = await _operationReceiver.receivePublished(
            _publishedBatches.removeAt(0),
          );
          if (hasReceivedAll) {
            await _refreshHouseholdMembers();
          } else {
            _isExchangeRequested = true;
          }
        } else {
          return;
        }
      }
    } on SessionRefusedException {
      _stopFor(_onSessionRefused);
    } on OutdatedApplicationException {
      _stopFor(_onApplicationOutdated);
    } finally {
      _isWorking = false;
    }
  }

  /// Arrête toute synchronisation : seuls une nouvelle session ou un nouveau
  /// lancement de l’application créent un autre objet.
  void _stopFor(void Function() onStopped) {
    if (!_isStopped) {
      stop();
      onStopped();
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
    if (hasReceived && !_isStopped) {
      await _refreshHouseholdMembers();
    }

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
    }

    return true;
  }

  /// Un échec ne relance rien de lui-même : seules les initiales en
  /// dépendent, et la prochaine synchronisation réessaiera.
  Future<void> _refreshHouseholdMembers() async {
    try {
      if (_isMemberRefreshDue) {
        await _householdMemberRefresher.refresh(_session);
        _isMemberRefreshDue = false;
      } else {
        await _householdMemberRefresher.refreshIfCheckerIsUnknown(_session);
      }
    } on HouseholdMembersUnavailableException {
      _isMemberRefreshDue = true;
    }
  }

  void _scheduleRetry() {
    if (_isStopped || _isInBackground) {
      return;
    }

    _retryTimer = Timer(retryDelay, () => unawaited(_synchronize()));
  }
}
