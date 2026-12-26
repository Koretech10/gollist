import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/repository/sync/drift_last_hlc_repository.dart';

void main() {
  const String deviceId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
  final Hlc firstHlc = Hlc.fromString('1734567890123-0000-$deviceId');
  final Hlc secondHlc = Hlc.fromString('1734567890123-0001-$deviceId');

  late GollistDatabase database;
  late DriftLastHlcRepository lastHlcRepository;

  setUp(() {
    database = GollistDatabase(NativeDatabase.memory());
    lastHlcRepository = DriftLastHlcRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> createDevice() async {
    await database
        .into(database.deviceStateTable)
        .insert(DeviceStateTableCompanion.insert(deviceId: deviceId));
  }

  test('ne trouve aucun HLC tant que rien n’est enregistré', () async {
    expect(await lastHlcRepository.findLastHlc(), isNull);

    await createDevice();

    expect(await lastHlcRepository.findLastHlc(), isNull);
  });

  test('remplace le dernier HLC sans toucher à l’identifiant', () async {
    await createDevice();

    await lastHlcRepository.saveLastHlc(firstHlc);
    await lastHlcRepository.saveLastHlc(secondHlc);

    expect(await lastHlcRepository.findLastHlc(), secondHlc);
    final DeviceState deviceState = await database
        .select(database.deviceStateTable)
        .getSingle();
    expect(deviceState.deviceId, deviceId);
  });

  test('annule l’enregistrement avec la transaction qui l’entoure', () async {
    await createDevice();
    await lastHlcRepository.saveLastHlc(firstHlc);

    await expectLater(
      database.transaction(() async {
        await lastHlcRepository.saveLastHlc(secondHlc);

        throw StateError('Écriture interrompue.');
      }),
      throwsStateError,
    );

    expect(await lastHlcRepository.findLastHlc(), firstHlc);
  });

  test('refuse un HLC sans identifiant d’appareil', () async {
    await expectLater(
      lastHlcRepository.saveLastHlc(firstHlc),
      throwsStateError,
    );
  });
}
