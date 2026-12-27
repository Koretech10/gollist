import 'package:gollist/domain/shopping_list/command/delete_item_command.dart';
import 'package:gollist/domain/sync/service/local_writer.dart';

class DeleteItemCommandHandler {
  DeleteItemCommandHandler(this._localWriter);

  final LocalWriter _localWriter;

  Future<void> call(DeleteItemCommand command) async {
    await _localWriter.delete(
      entityType: 'Item',
      entityId: command.itemId,
      authorId: command.authorId,
    );
  }
}
