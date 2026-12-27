import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/shopping_list/value_object/shopping_list_title.dart';
import 'package:gollist/ui/shopping_list/empty_shopping_list_view.dart';
import 'package:gollist/ui/shopping_list/first_shopping_list_provider.dart';
import 'package:gollist/ui/shopping_list/shopping_list_view.dart';
import 'package:gollist/ui/sync/sync_status_banner.dart';
import 'package:material_ui/material_ui.dart';

/// Premier écran une fois connecté : la première liste de courses, ou de quoi
/// en créer une.
class ShoppingListScreen extends ConsumerWidget {
  const ShoppingListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<ShoppingListTitle?> firstShoppingList = ref.watch(
      firstShoppingListProvider,
    );

    return ScaffoldMessenger(
      child: Scaffold(
        appBar: AppBar(title: Text(firstShoppingList.value?.name ?? 'Gollist')),
        body: SyncStatusBanner(child: _buildContent(firstShoppingList)),
      ),
    );
  }

  Widget _buildContent(AsyncValue<ShoppingListTitle?> firstShoppingList) {
    // Lecture locale, le temps d’une image : pas d’indicateur de chargement.
    if (!firstShoppingList.hasValue) {
      return const SizedBox.expand();
    }
    final ShoppingListTitle? shoppingList = firstShoppingList.value;
    if (shoppingList == null) {
      return const EmptyShoppingListView();
    }

    return ShoppingListView(shoppingListId: shoppingList.id);
  }
}
