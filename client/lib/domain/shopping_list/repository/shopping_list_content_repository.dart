import 'package:gollist/domain/shopping_list/value_object/category_title.dart';
import 'package:gollist/domain/shopping_list/value_object/item_line.dart';
import 'package:gollist/domain/shopping_list/value_object/shopping_list_title.dart';

/// Lit ce que l’écran affiche d’une liste. Chaque flux donne l’état actuel,
/// puis le nouvel état à chaque changement de la base, qu’il vienne de
/// l’utilisateur ou d’un autre appareil.
///
/// Les éléments supprimés n’y sont jamais ; les autres suivent leur position,
/// l’id départageant deux positions égales (CLAUDE.md §7).
abstract interface class ShoppingListContentRepository {
  /// La première liste non archivée, `null` s’il n’y en a aucune.
  Stream<ShoppingListTitle?> watchFirstShoppingList();

  Stream<List<CategoryTitle>> watchCategoryTitles(String shoppingListId);

  Stream<List<ItemLine>> watchItemLines(String shoppingListId);
}
