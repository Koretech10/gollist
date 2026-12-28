import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';

import 'generated/schema.dart';

void main() {
  final SchemaVerifier schemaVerifier = SchemaVerifier(GeneratedHelper());
  final int currentVersion = GeneratedHelper.versions.last;

  // Le schéma de référence de chaque version est conservé dans
  // drift_schemas/ par make client-gen. Une table modifiée sans changer
  // schemaVersion, ou une étape de migration incomplète, fait échouer ces
  // tests.
  for (final int initialVersion in GeneratedHelper.versions) {
    test(
      'une base de la version $initialVersion prend le schéma actuel',
      () async {
        final InitializedSchema initialSchema = await schemaVerifier.schemaAt(
          initialVersion,
        );
        final GollistDatabase database = GollistDatabase(
          initialSchema.newConnection(),
        );

        await schemaVerifier.migrateAndValidate(database, currentVersion);

        await database.close();
      },
    );
  }

  test('la version 3 garde l’état de l’appareil et la file', () async {
    const String deviceId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    const String hlc = '1734567890123-0000-$deviceId';
    final InitializedSchema initialSchema = await schemaVerifier.schemaAt(2);
    initialSchema.rawDatabase.execute(
      'INSERT INTO device_state (id, device_id, last_hlc) VALUES (1, ?, ?)',
      <Object>[deviceId, hlc],
    );
    initialSchema.rawDatabase.execute(
      'INSERT INTO operation_queue '
      '(id, action_id, author_id, kind, entity_type, entity_id, hlc) '
      "VALUES ('operation', 'action', 'author', 'delete', 'Item', 'item', ?)",
      <Object>[hlc],
    );
    final GollistDatabase database = GollistDatabase(
      initialSchema.newConnection(),
    );

    final DeviceState deviceState = await database
        .select(database.deviceStateTable)
        .getSingle();
    final QueuedOperation queuedOperation = await database
        .select(database.operationQueueTable)
        .getSingle();

    expect(deviceState.deviceId, deviceId);
    expect(deviceState.lastHlc.toString(), hlc);
    expect(deviceState.lastServerSequence, 0);
    expect(queuedOperation.id, 'operation');

    await database.close();
  });

  test('la version 4 garde l’état de l’appareil et la file, sans instance '
      'connue', () async {
    const String deviceId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    const String hlc = '1734567890123-0000-$deviceId';
    final InitializedSchema initialSchema = await schemaVerifier.schemaAt(3);
    initialSchema.rawDatabase.execute(
      'INSERT INTO device_state '
      '(id, device_id, last_hlc, last_server_sequence) VALUES (1, ?, ?, 42)',
      <Object>[deviceId, hlc],
    );
    initialSchema.rawDatabase.execute(
      'INSERT INTO operation_queue '
      '(id, action_id, author_id, kind, entity_type, entity_id, hlc) '
      "VALUES ('operation', 'action', 'author', 'delete', 'Item', 'item', ?)",
      <Object>[hlc],
    );
    final GollistDatabase database = GollistDatabase(
      initialSchema.newConnection(),
    );

    final DeviceState deviceState = await database
        .select(database.deviceStateTable)
        .getSingle();
    final QueuedOperation queuedOperation = await database
        .select(database.operationQueueTable)
        .getSingle();

    expect(deviceState.deviceId, deviceId);
    expect(deviceState.lastHlc.toString(), hlc);
    expect(deviceState.lastServerSequence, 42);
    expect(deviceState.instanceUrl, isNull);
    expect(queuedOperation.id, 'operation');

    await database.close();
  });

  test('la version 5 garde l’état de l’appareil et la file, sans membre '
      'connu', () async {
    const String deviceId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    const String hlc = '1734567890123-0000-$deviceId';
    final InitializedSchema initialSchema = await schemaVerifier.schemaAt(4);
    initialSchema.rawDatabase.execute(
      'INSERT INTO device_state '
      '(id, device_id, last_hlc, last_server_sequence, instance_url) '
      "VALUES (1, ?, ?, 42, 'https://gollist.exemple.fr')",
      <Object>[deviceId, hlc],
    );
    initialSchema.rawDatabase.execute(
      'INSERT INTO operation_queue '
      '(id, action_id, author_id, kind, entity_type, entity_id, hlc) '
      "VALUES ('operation', 'action', 'author', 'delete', 'Item', 'item', ?)",
      <Object>[hlc],
    );
    final GollistDatabase database = GollistDatabase(
      initialSchema.newConnection(),
    );

    final DeviceState deviceState = await database
        .select(database.deviceStateTable)
        .getSingle();
    final QueuedOperation queuedOperation = await database
        .select(database.operationQueueTable)
        .getSingle();

    expect(deviceState.deviceId, deviceId);
    expect(deviceState.lastServerSequence, 42);
    expect(deviceState.instanceUrl, 'https://gollist.exemple.fr');
    expect(queuedOperation.id, 'operation');
    expect(await database.select(database.householdMemberTable).get(), isEmpty);

    await database.close();
  });

  test('une base vierge prend le schéma actuel', () async {
    final GollistDatabase database = GollistDatabase(NativeDatabase.memory());

    await database.validateDatabaseSchema();

    await database.close();
  });
}
