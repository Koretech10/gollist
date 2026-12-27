import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/database/gollist_database_provider.dart';
import 'package:gollist/domain/sync/repository/operation_queue_repository.dart';
import 'package:gollist/repository/sync/drift_operation_queue_repository.dart';

final Provider<OperationQueueRepository> operationQueueRepositoryProvider =
    Provider<OperationQueueRepository>((Ref ref) {
      return DriftOperationQueueRepository(ref.watch(gollistDatabaseProvider));
    });
