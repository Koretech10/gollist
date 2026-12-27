import 'package:gollist/domain/shopping_list/command/update_item_label_command.dart';
import 'package:gollist/domain/sync/service/local_writer.dart';
import 'package:gollist/domain/sync/util/synced_text_validator.dart';

class UpdateItemLabelCommandHandler {
  UpdateItemLabelCommandHandler({
    required this._localWriter,
    required this._textValidator,
  });

  final LocalWriter _localWriter;
  final SyncedTextValidator _textValidator;

  /// Lève InvalidSyncedTextException pour un libellé vide ou trop long.
  Future<void> call(UpdateItemLabelCommand command) async {
    _textValidator.validate(command.label);

    await _localWriter.updateField(
      entityType: 'Item',
      entityId: command.itemId,
      field: 'label',
      fieldValue: command.label,
      authorId: command.authorId,
    );
  }
}
