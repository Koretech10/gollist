import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/sync/service/local_writer.dart';
import 'package:gollist/repository/core/transaction_runner_provider.dart';
import 'package:gollist/repository/sync/device_id_repository_provider.dart';
import 'package:gollist/repository/sync/last_hlc_repository_provider.dart';
import 'package:gollist/repository/sync/operation_queue_repository_provider.dart';
import 'package:gollist/repository/sync/synced_entity_repository_locator_provider.dart';
import 'package:gollist/ui/core/clock_provider.dart';
import 'package:gollist/ui/core/ulid_provider.dart';

final Provider<LocalWriter> localWriterProvider = Provider<LocalWriter>((
  Ref ref,
) {
  return LocalWriter(
    transactionRunner: ref.watch(transactionRunnerProvider),
    entityRepositoryLocator: ref.watch(syncedEntityRepositoryLocatorProvider),
    operationQueueRepository: ref.watch(operationQueueRepositoryProvider),
    deviceIdRepository: ref.watch(deviceIdRepositoryProvider),
    lastHlcRepository: ref.watch(lastHlcRepositoryProvider),
    clock: ref.watch(clockProvider),
    ulid: ref.watch(ulidProvider),
  );
});
