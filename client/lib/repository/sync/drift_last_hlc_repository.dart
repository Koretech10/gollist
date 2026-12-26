import 'package:drift/drift.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/repository/last_hlc_repository.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

class DriftLastHlcRepository implements LastHlcRepository {
  DriftLastHlcRepository(this._database);

  final GollistDatabase _database;

  @override
  Future<Hlc?> findLastHlc() async {
    final DeviceState? deviceState = await _database
        .select(_database.deviceStateTable)
        .getSingleOrNull();

    return deviceState?.lastHlc;
  }

  @override
  Future<void> saveLastHlc(Hlc lastHlc) async {
    final int updatedRowCount = await _database
        .update(_database.deviceStateTable)
        .write(DeviceStateTableCompanion(lastHlc: Value<Hlc?>(lastHlc)));

    // Impossible en pratique : créer un HLC demande l’identifiant de
    // l’appareil, enregistré sur la même ligne.
    if (updatedRowCount == 0) {
      throw StateError('L’appareil n’a pas encore d’identifiant.');
    }
  }
}
