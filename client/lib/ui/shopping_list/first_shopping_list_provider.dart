import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/shopping_list/value_object/shopping_list_title.dart';
import 'package:gollist/repository/shopping_list/shopping_list_content_repository_provider.dart';

/// La liste affichée à l’ouverture, `null` s’il n’en existe aucune.
final StreamProvider<ShoppingListTitle?> firstShoppingListProvider =
    StreamProvider<ShoppingListTitle?>((Ref ref) {
      return ref
          .watch(shoppingListContentRepositoryProvider)
          .watchFirstShoppingList();
    });
