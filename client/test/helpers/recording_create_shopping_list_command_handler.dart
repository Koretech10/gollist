import 'package:gollist/domain/shopping_list/command/create_shopping_list_command.dart';
import 'package:gollist/domain/shopping_list/command_handler/create_shopping_list_command_handler.dart';

/// Retient les commandes reçues.
class RecordingCreateShoppingListCommandHandler
    implements CreateShoppingListCommandHandler {
  final List<CreateShoppingListCommand> receivedCommands =
      <CreateShoppingListCommand>[];

  @override
  Future<void> call(CreateShoppingListCommand command) async {
    receivedCommands.add(command);
  }
}
