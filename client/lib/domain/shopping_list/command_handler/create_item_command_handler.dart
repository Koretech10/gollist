import 'package:gollist/domain/shopping_list/command/create_item_command.dart';
import 'package:gollist/domain/sync/service/local_writer.dart';
import 'package:gollist/domain/sync/util/synced_text_validator.dart';

class CreateItemCommandHandler {
  CreateItemCommandHandler({
    required this._localWriter,
    required this._textValidator,
  });

  final LocalWriter _localWriter;
  final SyncedTextValidator _textValidator;

  /// Lève InvalidSyncedTextException pour un libellé vide ou trop long.
  Future<void> call(CreateItemCommand command) async {
    _textValidator.validate(command.label);

    await _localWriter.create(
      entityType: 'Item',
      entityId: command.itemId,
      createdValue: <String, Object?>{
        'shoppingList': command.shoppingListId,
        'category': command.categoryId,
        'label': command.label,
        'isChecked': false,
        'position': command.position,
      },
      authorId: command.authorId,
    );
  }
}
