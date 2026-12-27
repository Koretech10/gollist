import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/sync/enum/sync_status.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/repository/sync/operation_queue_repository_provider.dart';
import 'package:gollist/ui/sync/operation_queue_scheduler.dart';
import 'package:gollist/ui/sync/operation_queue_sender_provider.dart';
import 'package:gollist/ui/user/session_provider.dart';

/// Fait tourner la synchronisation tant qu’une session est ouverte. Une
/// nouvelle session la relance, et efface le refus de la précédente.
class SyncStatusNotifier extends Notifier<SyncStatus> {
  @override
  SyncStatus build() {
    // La valeur seule : relire la session sans qu’elle change ne relance
    // rien.
    final Session? session = ref.watch(
      sessionProvider.select((AsyncValue<Session?> session) => session.value),
    );
    if (session == null) {
      return SyncStatus.active;
    }

    final OperationQueueScheduler operationQueueScheduler =
        OperationQueueScheduler(
          session: session,
          operationQueueRepository: ref.watch(operationQueueRepositoryProvider),
          operationQueueSender: ref.watch(operationQueueSenderProvider),
          onSessionRefused: _handleSessionRefusal,
        );
    final AppLifecycleListener appLifecycleListener = AppLifecycleListener(
      onResume: operationQueueScheduler.resume,
      onPause: operationQueueScheduler.pause,
    );
    ref.onDispose(appLifecycleListener.dispose);
    ref.onDispose(operationQueueScheduler.stop);
    operationQueueScheduler.start();

    return SyncStatus.active;
  }

  void _handleSessionRefusal() {
    state = SyncStatus.sessionRefused;
  }
}
