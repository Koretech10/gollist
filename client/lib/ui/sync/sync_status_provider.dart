import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/sync/enum/sync_status.dart';
import 'package:gollist/ui/sync/sync_status_notifier.dart';

/// Lire ce provider lance la synchronisation : GollistApp l’observe pendant
/// toute la vie de l’application.
final NotifierProvider<SyncStatusNotifier, SyncStatus> syncStatusProvider =
    NotifierProvider<SyncStatusNotifier, SyncStatus>(SyncStatusNotifier.new);
