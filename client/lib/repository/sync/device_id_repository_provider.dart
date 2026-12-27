import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/database/gollist_database_provider.dart';
import 'package:gollist/domain/sync/repository/device_id_repository.dart';
import 'package:gollist/repository/sync/drift_device_id_repository.dart';
import 'package:gollist/ui/core/ulid_provider.dart';

final Provider<DeviceIdRepository> deviceIdRepositoryProvider =
    Provider<DeviceIdRepository>((Ref ref) {
      return DriftDeviceIdRepository(
        database: ref.watch(gollistDatabaseProvider),
        ulid: ref.watch(ulidProvider),
      );
    });
