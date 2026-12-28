import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/shopping_list/command/create_shopping_list_command.dart';
import 'package:gollist/domain/sync/util/position_generator.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/ui/core/ulid_provider.dart';
import 'package:gollist/ui/shopping_list/create_shopping_list_command_handler_provider.dart';
import 'package:gollist/ui/shopping_list/empty_shopping_list_view.dart';
import 'package:gollist/ui/user/session_provider.dart';
import 'package:material_ui/material_ui.dart';

class EmptyShoppingListViewState extends ConsumerState<EmptyShoppingListView> {
  static const String _shoppingListName = 'Courses';

  /// Un double appui ne crée qu’une liste. Reste vrai après la création :
  /// la nouvelle liste remplace cette vue, mais un instant plus tard.
  bool _isCreating = false;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            'Aucune liste pour l’instant',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _createShoppingList,
            child: const Text('Créer une liste'),
          ),
        ],
      ),
    );
  }

  Future<void> _createShoppingList() async {
    final Session? session = ref.read(sessionProvider).value;
    if (_isCreating || session == null) {
      return;
    }

    _isCreating = true;
    try {
      await ref
          .read(createShoppingListCommandHandlerProvider)
          .call(
            CreateShoppingListCommand(
              shoppingListId: ref.read(ulidProvider).generate(),
              name: _shoppingListName,
              position: PositionGenerator.firstPosition,
              authorId: session.userId,
            ),
          );
    } on Object {
      _isCreating = false;
      rethrow;
    }
  }
}
