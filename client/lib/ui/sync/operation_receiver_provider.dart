import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/api/sync/operation_transport_provider.dart';
import 'package:gollist/domain/sync/service/operation_applier.dart';
import 'package:gollist/domain/sync/service/operation_receiver.dart';
import 'package:gollist/repository/core/transaction_runner_provider.dart';
import 'package:gollist/repository/sync/device_id_repository_provider.dart';
import 'package:gollist/repository/sync/last_hlc_repository_provider.dart';
import 'package:gollist/repository/sync/last_server_sequence_repository_provider.dart';
import 'package:gollist/repository/sync/orphan_tombstone_repository_provider.dart';
import 'package:gollist/repository/sync/synced_entity_repository_locator_provider.dart';
import 'package:gollist/ui/core/clock_provider.dart';

final Provider<OperationReceiver>
operationReceiverProvider = Provider<OperationReceiver>((Ref ref) {
  return OperationReceiver(
    transactionRunner: ref.watch(transactionRunnerProvider),
    operationTransport: ref.watch(operationTransportProvider),
    operationApplier: OperationApplier(
      entityRepositoryLocator: ref.watch(syncedEntityRepositoryLocatorProvider),
      orphanTombstoneRepository: ref.watch(orphanTombstoneRepositoryProvider),
    ),
    deviceIdRepository: ref.watch(deviceIdRepositoryProvider),
    lastHlcRepository: ref.watch(lastHlcRepositoryProvider),
    lastServerSequenceRepository: ref.watch(
      lastServerSequenceRepositoryProvider,
    ),
    clock: ref.watch(clockProvider),
  );
});
