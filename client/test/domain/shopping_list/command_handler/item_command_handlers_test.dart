import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/shopping_list/command/check_item_command.dart';
import 'package:gollist/domain/shopping_list/command/create_item_command.dart';
import 'package:gollist/domain/shopping_list/command/delete_item_command.dart';
import 'package:gollist/domain/shopping_list/command/update_item_label_command.dart';
import 'package:gollist/domain/shopping_list/command_handler/check_item_command_handler.dart';
import 'package:gollist/domain/shopping_list/command_handler/create_item_command_handler.dart';
import 'package:gollist/domain/shopping_list/command_handler/delete_item_command_handler.dart';
import 'package:gollist/domain/shopping_list/command_handler/update_item_label_command_handler.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/exception/invalid_synced_text_exception.dart';
import 'package:gollist/domain/sync/util/synced_text_validator.dart';

import '../../../helpers/local_writer_fixture.dart';

/// Les quatre commandes d’un article partagent la même mise en place : un
/// article créé, puis modifié par un autre membre du foyer.
void main() {
  const String itemId = '01JFZ9B0000000000000000001';
  const String shoppingListId = '01JFZ9C0000000000000000001';
  const String categoryId = '01JFZ9D0000000000000000001';
  const String authorId = '01JFZ9A0000000000000000001';
  const String otherAuthorId = '01JFZ9A0000000000000000002';

  late LocalWriterFixture fixture;

  setUp(() {
    fixture = LocalWriterFixture();
  });

  tearDown(() async {
    await fixture.close();
  });

  Future<void> createItem({String label = '2 L lait'}) async {
    await CreateItemCommandHandler(
      localWriter: fixture.localWriter,
      textValidator: const SyncedTextValidator(),
    ).call(
      CreateItemCommand(
        itemId: itemId,
        shoppingListId: shoppingListId,
        categoryId: categoryId,
        label: label,
        position: 'V',
        authorId: authorId,
      ),
    );
  }

  Future<void> updateLabel(String label) async {
    await UpdateItemLabelCommandHandler(
      localWriter: fixture.localWriter,
      textValidator: const SyncedTextValidator(),
    ).call(
      UpdateItemLabelCommand(
        itemId: itemId,
        label: label,
        authorId: otherAuthorId,
      ),
    );
  }

  Future<void> checkItem({required bool isChecked}) async {
    await CheckItemCommandHandler(fixture.localWriter).call(
      CheckItemCommand(
        itemId: itemId,
        isChecked: isChecked,
        authorId: otherAuthorId,
      ),
    );
  }

  Future<Item> findItem() async {
    return (await fixture.findItems()).single;
  }

  Future<QueuedOperation> findLastOperation() async {
    return (await fixture.findQueuedOperations()).last;
  }

  test('crée un article non coché', () async {
    await createItem();

    final Item item = await findItem();
    expect(item.id, itemId);
    expect(item.shoppingListId, shoppingListId);
    expect(item.categoryId, categoryId);
    expect(item.label, '2 L lait');
    expect(item.isChecked, isFalse);
    expect(item.checkedById, isNull);
    expect(item.checkedAt, isNull);
    expect(item.updatedById, authorId);

    final QueuedOperation operation = await findLastOperation();
    expect(operation.kind, OperationKind.create);
    expect(operation.entityType, 'Item');
    expect(operation.entityId, itemId);
    expect(operation.authorId, authorId);
    expect(operation.field, isNull);
    // CLAUDE.md §7 : l’entité complète, avec les noms du protocole.
    expect(jsonDecode(operation.value ?? ''), <String, Object?>{
      'shoppingList': shoppingListId,
      'category': categoryId,
      'label': '2 L lait',
      'isChecked': false,
      'position': 'V',
    });
  });

  test('modifie le libellé', () async {
    await createItem();

    await updateLabel('3 L lait');

    final Item item = await findItem();
    expect(item.label, '3 L lait');
    expect(item.updatedById, otherAuthorId);

    final QueuedOperation operation = await findLastOperation();
    expect(operation.kind, OperationKind.update);
    expect(operation.field, 'label');
    expect(operation.value, '"3 L lait"');
  });

  test('coche, avec l’auteur et l’heure du geste, puis décoche', () async {
    await createItem();
    final DateTime checkedAt = DateTime.utc(2026, 12, 27, 10, 30);
    fixture.clock.setTime(checkedAt);

    await checkItem(isChecked: true);

    final Item checkedItem = await findItem();
    expect(checkedItem.isChecked, isTrue);
    expect(checkedItem.checkedById, otherAuthorId);
    expect(checkedItem.checkedAt, checkedAt);
    expect((await findLastOperation()).field, 'isChecked');
    expect((await findLastOperation()).value, 'true');

    await checkItem(isChecked: false);

    final Item uncheckedItem = await findItem();
    expect(uncheckedItem.isChecked, isFalse);
    expect(uncheckedItem.checkedById, isNull);
    expect(uncheckedItem.checkedAt, isNull);
    expect((await findLastOperation()).value, 'false');
  });

  test('supprime en gardant la ligne comme pierre tombale', () async {
    await createItem();

    await DeleteItemCommandHandler(fixture.localWriter)
        .call(const DeleteItemCommand(itemId: itemId, authorId: authorId));

    final QueuedOperation operation = await findLastOperation();
    expect(operation.kind, OperationKind.delete);
    expect(operation.field, isNull);
    expect(operation.value, isNull);

    final Item item = await findItem();
    expect(item.deletedHlc, operation.hlc);
    expect(item.deletedAt, isNotNull);
  });

  test('refuse un libellé que le serveur refuserait', () async {
    await expectLater(
      createItem(label: ' '),
      throwsA(isA<InvalidSyncedTextException>()),
    );
    expect(await fixture.findItems(), isEmpty);

    await createItem();
    await expectLater(
      updateLabel(''),
      throwsA(isA<InvalidSyncedTextException>()),
    );
    expect(await fixture.findQueuedOperations(), hasLength(1));
  });
}
