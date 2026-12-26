import 'package:gollist/domain/shopping_list/command/check_item_command.dart';
import 'package:gollist/domain/sync/service/local_writer.dart';

class CheckItemCommandHandler {
  CheckItemCommandHandler(this._localWriter);

  final LocalWriter _localWriter;

  Future<void> call(CheckItemCommand command) async {
    await _localWriter.updateField(
      entityType: 'Item',
      entityId: command.itemId,
      field: 'isChecked',
      fieldValue: command.isChecked,
      authorId: command.authorId,
    );
  }
}
