import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/core/util/ulid.dart';
import 'package:gollist/repository/sync/drift_device_id_repository.dart';

import '../../helpers/fixed_clock.dart';

void main() {
  late GollistDatabase database;

  setUp(() {
    database = GollistDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  DriftDeviceIdRepository createRepository({required int randomSeed}) {
    return DriftDeviceIdRepository(
      database: database,
      ulid: Ulid(
        clock: FixedClock(DateTime.utc(2026, 12, 26)),
        random: Random(randomSeed),
      ),
    );
  }

  test('crée un ULID au premier lancement', () async {
    final String deviceId = await createRepository(randomSeed: 1)
        .findOrCreateDeviceId();

    expect(deviceId, matches(RegExp(r'^[0-7][0-9A-HJKMNP-TV-Z]{25}$')));
  });

  test('garde le même identifiant au lancement suivant', () async {
    final String firstDeviceId = await createRepository(randomSeed: 1)
        .findOrCreateDeviceId();

    final String secondDeviceId = await createRepository(randomSeed: 2)
        .findOrCreateDeviceId();

    expect(secondDeviceId, firstDeviceId);
  });

  test('donne le même identifiant à deux appels simultanés', () async {
    final List<String> deviceIds = await Future.wait(<Future<String>>[
      createRepository(randomSeed: 1).findOrCreateDeviceId(),
      createRepository(randomSeed: 2).findOrCreateDeviceId(),
    ]);

    expect(deviceIds[1], deviceIds[0]);
  });
}
