import 'package:drift/drift.dart';
import 'package:gollist/database/converter/hlc_converter.dart';

/// Les articles d’une liste, comme l’entité Item du serveur.
@DataClassName('Item')
class ItemTable extends Table {
  @override
  String get tableName => 'item';

  late final TextColumn id = text()();

  /// Sans clé étrangère, comme la catégorie : l’instantané du serveur garde
  /// un article dont la liste ou la catégorie est supprimée, mais réduit
  /// celles-ci à leur pierre tombale (CLAUDE.md §7).
  late final TextColumn shoppingListId = text()();

  late final TextColumn categoryId = text()();
  late final TextColumn categoryHlc = text().map(const HlcConverter())();

  late final TextColumn label = text()();
  late final TextColumn labelHlc = text().map(const HlcConverter())();

  late final BoolColumn isChecked = boolean()();
  late final TextColumn isCheckedHlc = text().map(const HlcConverter())();

  /// Déduits de l’auteur et du HLC de l’opération qui a coché l’article,
  /// vides s’il ne l’est pas.
  late final TextColumn checkedById = text().nullable()();
  late final DateTimeColumn checkedAt = dateTime().nullable()();

  /// Auteur de la dernière modification, quel que soit le champ.
  late final TextColumn updatedById = text()();

  late final TextColumn position = text()();
  late final TextColumn positionHlc = text().map(const HlcConverter())();

  late final DateTimeColumn deletedAt = dateTime().nullable()();
  late final TextColumn deletedHlc = text()
      .map(const HlcConverter())
      .nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
