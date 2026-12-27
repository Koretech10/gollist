import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:gollist/database/converter/hlc_converter.dart';
import 'package:gollist/database/converter/operation_kind_converter.dart';
import 'package:gollist/database/gollist_database.steps.dart';
import 'package:gollist/domain/shopping_list/entity/category_table.dart';
import 'package:gollist/domain/shopping_list/entity/item_table.dart';
import 'package:gollist/domain/shopping_list/entity/shopping_list_table.dart';
import 'package:gollist/domain/sync/entity/device_state_table.dart';
import 'package:gollist/domain/sync/entity/operation_queue_table.dart';
import 'package:gollist/domain/sync/entity/orphan_tombstone_table.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/domain/user/entity/household_member_table.dart';

part 'gollist_database.g.dart';

/// Base locale de l'appareil (SQLite, via drift).
@DriftDatabase(
  tables: <Type>[
    ShoppingListTable,
    CategoryTable,
    ItemTable,
    OperationQueueTable,
    DeviceStateTable,
    OrphanTombstoneTable,
    HouseholdMemberTable,
  ],
)
class GollistDatabase extends _$GollistDatabase {
  /// Ouvre la base d'une connexion donnée : en mémoire dans les tests.
  GollistDatabase(super.connection);

  /// Ouvre le fichier de la base sur l'appareil. La connexion n'est établie
  /// qu'à la première requête.
  GollistDatabase.onDevice() : super(driftDatabase(name: 'gollist'));

  // Toute modification du schéma incrémente ce numéro et ajoute une étape de
  // migration testée (docs/normes/client.md §5). drift_dev ne lit ce numéro
  // que s'il est écrit avec « => ».
  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onUpgrade: stepByStep(
        from1To2: (Migrator migrator, Schema2 schema) async {
          await migrator.createTable(schema.shoppingList);
          await migrator.createTable(schema.category);
          await migrator.createTable(schema.item);
          await migrator.createTable(schema.operationQueue);
          await migrator.createTable(schema.deviceState);
        },
        from2To3: (Migrator migrator, Schema3 schema) async {
          await migrator.addColumn(
            schema.deviceState,
            schema.deviceState.lastServerSequence,
          );
          await migrator.createTable(schema.orphanTombstone);
        },
        from3To4: (Migrator migrator, Schema4 schema) async {
          await migrator.addColumn(
            schema.deviceState,
            schema.deviceState.instanceUrl,
          );
        },
        from4To5: (Migrator migrator, Schema5 schema) async {
          await migrator.createTable(schema.householdMember);
        },
      ),
    );
  }
}
