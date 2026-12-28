import 'package:gollist/domain/shopping_list/repository/shopping_list_content_repository.dart';
import 'package:gollist/domain/shopping_list/value_object/category_title.dart';
import 'package:gollist/domain/shopping_list/value_object/item_line.dart';
import 'package:gollist/domain/shopping_list/value_object/shopping_list_title.dart';

/// Donne une seule fois un contenu fixe, vide par défaut : une vraie base
/// laisserait des minuteurs en attente à la fin d’un test de widget.
class FakeShoppingListContentRepository
    implements ShoppingListContentRepository {
  const FakeShoppingListContentRepository({
    this.shoppingListTitle,
    this.categoryTitles = const <CategoryTitle>[],
    this.itemLines = const <ItemLine>[],
  });

  final ShoppingListTitle? shoppingListTitle;
  final List<CategoryTitle> categoryTitles;
  final List<ItemLine> itemLines;

  @override
  Stream<ShoppingListTitle?> watchFirstShoppingList() {
    return Stream<ShoppingListTitle?>.value(shoppingListTitle);
  }

  @override
  Stream<List<CategoryTitle>> watchCategoryTitles(String shoppingListId) {
    return Stream<List<CategoryTitle>>.value(categoryTitles);
  }

  @override
  Stream<List<ItemLine>> watchItemLines(String shoppingListId) {
    return Stream<List<ItemLine>>.value(itemLines);
  }
}
