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

  test('une base vierge prend le schéma actuel', () async {
    final GollistDatabase database = GollistDatabase(NativeDatabase.memory());

    await database.validateDatabaseSchema();

    await database.close();
  });
}
