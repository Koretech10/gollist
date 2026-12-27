import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/repository/sync/drift_last_server_sequence_repository.dart';

void main() {
  late GollistDatabase database;
  late DriftLastServerSequenceRepository lastServerSequenceRepository;

  setUp(() {
    database = GollistDatabase(NativeDatabase.memory());
    lastServerSequenceRepository = DriftLastServerSequenceRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('part de 0, puis garde le dernier numéro enregistré', () async {
    expect(await lastServerSequenceRepository.findLastServerSequence(), 0);

    await database
        .into(database.deviceStateTable)
        .insert(
          DeviceStateTableCompanion.insert(
            deviceId: '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3',
          ),
        );
    expect(await lastServerSequenceRepository.findLastServerSequence(), 0);

    await lastServerSequenceRepository.saveLastServerSequence(7);
    await lastServerSequenceRepository.saveLastServerSequence(12);
    expect(await lastServerSequenceRepository.findLastServerSequence(), 12);
  });

  test('refuse un numéro sans identifiant d’appareil', () async {
    await expectLater(
      lastServerSequenceRepository.saveLastServerSequence(7),
      throwsStateError,
    );
  });
}
