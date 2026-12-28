import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/ui/shopping_list/empty_shopping_list_view_state.dart';

/// Invite à créer la première liste. Provisoire : l’écran des listes (F01)
/// permettra de la nommer.
class EmptyShoppingListView extends ConsumerStatefulWidget {
  const EmptyShoppingListView({super.key});

  @override
  EmptyShoppingListViewState createState() {
    return EmptyShoppingListViewState();
  }
}
