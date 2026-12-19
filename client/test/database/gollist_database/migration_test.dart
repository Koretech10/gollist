import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';

import 'generated/schema.dart';

void main() {
  final SchemaVerifier schemaVerifier = SchemaVerifier(GeneratedHelper());

  // Le schéma de référence de chaque version est conservé dans
  // drift_schemas/ par make client-gen. Une table modifiée sans changer
  // schemaVersion fait échouer ce test.
  test('crée le schéma de la version 1 sur une base vierge', () async {
    final InitializedSchema initialSchema = await schemaVerifier.schemaAt(1);
    final GollistDatabase database = GollistDatabase(
      initialSchema.newConnection(),
    );

    await schemaVerifier.migrateAndValidate(database, 1);

    await database.close();
  });
}
