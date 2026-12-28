import 'package:gollist/domain/core/repository/transaction_runner.dart';
import 'package:gollist/domain/core/util/ulid.dart';
import 'package:gollist/domain/shopping_list/command/create_shopping_list_command.dart';
import 'package:gollist/domain/shopping_list/util/category_section_arranger.dart';
import 'package:gollist/domain/sync/service/local_writer.dart';
import 'package:gollist/domain/sync/util/position_generator.dart';
import 'package:gollist/domain/sync/util/synced_text_validator.dart';

class CreateShoppingListCommandHandler {
  CreateShoppingListCommandHandler({
    required this._transactionRunner,
    required this._localWriter,
    required this._textValidator,
    required this._ulid,
  });

  final TransactionRunner _transactionRunner;
  final LocalWriter _localWriter;
  final SyncedTextValidator _textValidator;
  final Ulid _ulid;

  /// Lève InvalidSyncedTextException pour un nom vide ou trop long.
  Future<void> call(CreateShoppingListCommand command) async {
    _textValidator.validate(command.name);
    final String actionId = _ulid.generate();

    // Une liste a toujours au moins une catégorie : les deux créations sont
    // enregistrées ensemble, et s’annuleront ensemble (F13).
    await _transactionRunner.run(() async {
      await _localWriter.create(
        entityType: 'ShoppingList',
        entityId: command.shoppingListId,
        createdValue: <String, Object?>{
          'name': command.name,
          'isArchived': false,
          'position': command.position,
        },
        authorId: command.authorId,
        actionId: actionId,
      );
      await _localWriter.create(
        entityType: 'Category',
        entityId: _ulid.generate(),
        createdValue: <String, Object?>{
          'shoppingList': command.shoppingListId,
          'name': CategorySectionArranger.defaultCategoryName,
          'position': PositionGenerator.firstPosition,
          'isDefault': true,
        },
        authorId: command.authorId,
        actionId: actionId,
      );
    });
  }
}
