import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/database/gollist_database_provider.dart';
import 'package:gollist/domain/sync/repository/local_instance_repository.dart';
import 'package:gollist/repository/sync/device_id_repository_provider.dart';
import 'package:gollist/repository/sync/drift_local_instance_repository.dart';

final Provider<LocalInstanceRepository> localInstanceRepositoryProvider =
    Provider<LocalInstanceRepository>((Ref ref) {
      return DriftLocalInstanceRepository(
        database: ref.watch(gollistDatabaseProvider),
        deviceIdRepository: ref.watch(deviceIdRepositoryProvider),
      );
    });
