import 'package:drift/drift.dart';
import 'package:gollist/database/converter/hlc_converter.dart';

/// Les catégories d’une liste (F06), comme l’entité Category du serveur.
@DataClassName('Category')
class CategoryTable extends Table {
  @override
  String get tableName => 'category';

  late final TextColumn id = text()();

  /// Sans clé étrangère : l’instantané du serveur réduit une liste supprimée
  /// à sa pierre tombale (CLAUDE.md §7), sa ligne peut donc manquer.
  late final TextColumn shoppingListId = text()();

  late final TextColumn name = text()();
  late final TextColumn nameHlc = text().map(const HlcConverter())();

  late final TextColumn position = text()();
  late final TextColumn positionHlc = text().map(const HlcConverter())();

  /// Vrai pour « Sans catégorie ». Fixé à la création, donc sans HLC.
  late final BoolColumn isDefault = boolean()();

  late final DateTimeColumn deletedAt = dateTime().nullable()();
  late final TextColumn deletedHlc = text()
      .map(const HlcConverter())
      .nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
