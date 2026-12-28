import 'package:gollist/domain/shopping_list/command/check_item_command.dart';
import 'package:gollist/domain/shopping_list/command_handler/check_item_command_handler.dart';

/// Retient les commandes reçues, et échoue à la demande.
class RecordingCheckItemCommandHandler implements CheckItemCommandHandler {
  final List<CheckItemCommand> receivedCommands = <CheckItemCommand>[];

  Exception? failure;

  @override
  Future<void> call(CheckItemCommand command) async {
    receivedCommands.add(command);
    final Exception? currentFailure = failure;
    if (currentFailure != null) {
      throw currentFailure;
    }
  }
}
