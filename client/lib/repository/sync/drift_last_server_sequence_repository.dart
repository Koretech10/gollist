import 'package:drift/drift.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/repository/last_server_sequence_repository.dart';

class DriftLastServerSequenceRepository
    implements LastServerSequenceRepository {
  DriftLastServerSequenceRepository(this._database);

  final GollistDatabase _database;

  @override
  Future<int> findLastServerSequence() async {
    final DeviceState? deviceState = await _database
        .select(_database.deviceStateTable)
        .getSingleOrNull();
    if (deviceState == null) {
      return 0;
    }

    return deviceState.lastServerSequence;
  }

  @override
  Future<void> saveLastServerSequence(int lastServerSequence) async {
    final int updatedRowCount = await _database
        .update(_database.deviceStateTable)
        .write(
          DeviceStateTableCompanion(
            lastServerSequence: Value<int>(lastServerSequence),
          ),
        );

    // Impossible en pratique : la réception crée d’abord l’identifiant de
    // l’appareil, enregistré sur la même ligne.
    if (updatedRowCount == 0) {
      throw StateError('L’appareil n’a pas encore d’identifiant.');
    }
  }
}
