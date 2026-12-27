import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:gollist/domain/shopping_list/value_object/category_title.dart';
import 'package:gollist/repository/shopping_list/shopping_list_content_repository_provider.dart';

/// Les catégories d’une liste, désignée par son id.
final StreamProviderFamily<List<CategoryTitle>, String> categoryTitlesProvider =
    StreamProvider.autoDispose.family<List<CategoryTitle>, String>((
      Ref ref,
      String shoppingListId,
    ) {
      return ref
          .watch(shoppingListContentRepositoryProvider)
          .watchCategoryTitles(shoppingListId);
    });
