import 'package:drift/drift.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/core/util/ulid.dart';
import 'package:gollist/domain/sync/repository/device_id_repository.dart';

class DriftDeviceIdRepository implements DeviceIdRepository {
  DriftDeviceIdRepository({required this._database, required this._ulid});

  final GollistDatabase _database;
  final Ulid _ulid;

  @override
  Future<String> findOrCreateDeviceId() async {
    // La table n’accepte qu’une ligne : si elle existe déjà, l’insertion est
    // ignorée, même quand deux appels se croisent.
    await _database
        .into(_database.deviceStateTable)
        .insert(
          DeviceStateTableCompanion.insert(deviceId: _ulid.generate()),
          mode: InsertMode.insertOrIgnore,
        );

    final DeviceState deviceState = await _database
        .select(_database.deviceStateTable)
        .getSingle();

    return deviceState.deviceId;
  }
}
