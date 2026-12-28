import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/database/gollist_database_provider.dart';
import 'package:gollist/domain/shopping_list/repository/shopping_list_content_repository.dart';
import 'package:gollist/repository/shopping_list/drift_shopping_list_content_repository.dart';

final Provider<ShoppingListContentRepository>
shoppingListContentRepositoryProvider = Provider<ShoppingListContentRepository>(
  (Ref ref) {
    return DriftShoppingListContentRepository(
      ref.watch(gollistDatabaseProvider),
    );
  },
);
