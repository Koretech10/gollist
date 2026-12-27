import 'package:drift/drift.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/repository/device_id_repository.dart';
import 'package:gollist/domain/sync/repository/local_instance_repository.dart';

class DriftLocalInstanceRepository implements LocalInstanceRepository {
  DriftLocalInstanceRepository({
    required this._database,
    required this._deviceIdRepository,
  });

  final GollistDatabase _database;
  final DeviceIdRepository _deviceIdRepository;

  @override
  Future<Uri?> findInstanceUrl() async {
    final DeviceState? deviceState = await _database
        .select(_database.deviceStateTable)
        .getSingleOrNull();
    final String? instanceUrl = deviceState?.instanceUrl;
    if (instanceUrl == null) {
      return null;
    }

    return Uri.parse(instanceUrl);
  }

  @override
  Future<void> eraseForInstance(Uri instanceUrl) async {
    await _database.transaction(() async {
      // Toutes les tables de la base, celles à venir comprises.
      for (final TableInfo<Table, Object?> table in _database.allTables) {
        await _database.delete(table).go();
      }

      // Crée la ligne où s’enregistre l’instance.
      await _deviceIdRepository.findOrCreateDeviceId();
      await _database
          .update(_database.deviceStateTable)
          .write(
            DeviceStateTableCompanion(
              instanceUrl: Value<String?>(instanceUrl.toString()),
            ),
          );
    });
  }
}
