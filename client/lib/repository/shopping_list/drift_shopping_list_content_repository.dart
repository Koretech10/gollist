import 'package:drift/drift.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/shopping_list/repository/shopping_list_content_repository.dart';
import 'package:gollist/domain/shopping_list/value_object/category_title.dart';
import 'package:gollist/domain/shopping_list/value_object/item_line.dart';
import 'package:gollist/domain/shopping_list/value_object/shopping_list_title.dart';

class DriftShoppingListContentRepository
    implements ShoppingListContentRepository {
  DriftShoppingListContentRepository(this._database);

  final GollistDatabase _database;

  @override
  Stream<ShoppingListTitle?> watchFirstShoppingList() {
    final SimpleSelectStatement<$ShoppingListTableTable, ShoppingList> query =
        _database.select(_database.shoppingListTable)
          ..where(
            ($ShoppingListTableTable shoppingList) =>
                shoppingList.isArchived.equals(false) &
                shoppingList.deletedHlc.isNull(),
          )
          ..orderBy(<OrderClauseGenerator<$ShoppingListTableTable>>[
            ($ShoppingListTableTable shoppingList) =>
                OrderingTerm.asc(shoppingList.position),
            ($ShoppingListTableTable shoppingList) =>
                OrderingTerm.asc(shoppingList.id),
          ])
          ..limit(1);

    return query.map((ShoppingList shoppingList) {
      return ShoppingListTitle(id: shoppingList.id, name: shoppingList.name);
    }).watchSingleOrNull();
  }

  @override
  Stream<List<CategoryTitle>> watchCategoryTitles(String shoppingListId) {
    final SimpleSelectStatement<$CategoryTableTable, Category> query =
        _database.select(_database.categoryTable)
          ..where(
            ($CategoryTableTable category) =>
                category.shoppingListId.equals(shoppingListId) &
                category.deletedHlc.isNull(),
          )
          ..orderBy(<OrderClauseGenerator<$CategoryTableTable>>[
            ($CategoryTableTable category) =>
                OrderingTerm.asc(category.position),
            ($CategoryTableTable category) => OrderingTerm.asc(category.id),
          ]);

    return query.map((Category category) {
      return CategoryTitle(
        id: category.id,
        name: category.name,
        isDefault: category.isDefault,
      );
    }).watch();
  }

  @override
  Stream<List<ItemLine>> watchItemLines(String shoppingListId) {
    final $ItemTableTable item = _database.itemTable;
    final $HouseholdMemberTableTable checker = _database.householdMemberTable;
    final JoinedSelectStatement<HasResultSet, Object?> query =
        _database.select(item).join(<Join<HasResultSet, Object?>>[
            leftOuterJoin(checker, checker.id.equalsExp(item.checkedById)),
          ])
          ..where(
            item.shoppingListId.equals(shoppingListId) &
                item.deletedHlc.isNull(),
          )
          ..orderBy(<OrderingTerm>[
            OrderingTerm.asc(item.position),
            OrderingTerm.asc(item.id),
          ]);

    return query.map((TypedResult row) {
      final Item itemRow = row.readTable(item);

      return ItemLine(
        itemId: itemRow.id,
        categoryId: itemRow.categoryId,
        label: itemRow.label,
        isChecked: itemRow.isChecked,
        checkerName: row.readTableOrNull(checker)?.name,
      );
    }).watch();
  }
}
