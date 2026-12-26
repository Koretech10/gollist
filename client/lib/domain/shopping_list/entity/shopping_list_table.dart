import 'package:drift/drift.dart';
import 'package:gollist/database/converter/hlc_converter.dart';

/// Les listes de courses (F01), comme l’entité ShoppingList du serveur.
///
/// Chaque champ synchronisé porte le HLC de sa valeur ; une liste supprimée
/// garde sa ligne comme pierre tombale (CLAUDE.md §7).
@DataClassName('ShoppingList')
class ShoppingListTable extends Table {
  @override
  String get tableName => 'shopping_list';

  late final TextColumn id = text()();

  late final TextColumn name = text()();
  late final TextColumn nameHlc = text().map(const HlcConverter())();

  late final BoolColumn isArchived = boolean()();
  late final TextColumn isArchivedHlc = text().map(const HlcConverter())();

  /// Clé d’indexation fractionnaire. SQLite compare les textes dans l’ordre
  /// binaire, comme String.compareTo() et COLLATE "C" côté serveur.
  late final TextColumn position = text()();
  late final TextColumn positionHlc = text().map(const HlcConverter())();

  late final DateTimeColumn deletedAt = dateTime().nullable()();
  late final TextColumn deletedHlc = text()
      .map(const HlcConverter())
      .nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
