import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/api/sync/operation_transport_provider.dart';
import 'package:gollist/domain/sync/service/operation_queue_sender.dart';
import 'package:gollist/repository/sync/operation_queue_repository_provider.dart';

final Provider<OperationQueueSender> operationQueueSenderProvider =
    Provider<OperationQueueSender>((Ref ref) {
      return OperationQueueSender(
        operationQueueRepository: ref.watch(operationQueueRepositoryProvider),
        operationTransport: ref.watch(operationTransportProvider),
      );
    });
