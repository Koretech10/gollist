import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/core/util/ulid.dart';
import 'package:gollist/domain/shopping_list/command/create_shopping_list_command.dart';
import 'package:gollist/domain/shopping_list/command_handler/create_shopping_list_command_handler.dart';
import 'package:gollist/domain/sync/exception/invalid_synced_text_exception.dart';
import 'package:gollist/domain/sync/exception/unwritable_entity_exception.dart';
import 'package:gollist/domain/sync/util/synced_text_validator.dart';
import 'package:gollist/repository/core/drift_transaction_runner.dart';

import '../../../helpers/local_writer_fixture.dart';

void main() {
  const String shoppingListId = '01JFZ9C0000000000000000001';
  const String authorId = '01JFZ9A0000000000000000001';

  late LocalWriterFixture fixture;

  setUp(() {
    fixture = LocalWriterFixture();
  });

  tearDown(() async {
    await fixture.close();
  });

  Future<void> createList({String name = 'Courses'}) async {
    await CreateShoppingListCommandHandler(
      transactionRunner: DriftTransactionRunner(fixture.database),
      localWriter: fixture.localWriter,
      textValidator: const SyncedTextValidator(),
      ulid: Ulid(clock: fixture.clock, random: Random(2)),
    ).call(
      CreateShoppingListCommand(
        shoppingListId: shoppingListId,
        name: name,
        position: 'V',
        authorId: authorId,
      ),
    );
  }

  test('crée la liste et « Sans catégorie » en une seule action', () async {
    await createList();

    final ShoppingList shoppingList = await fixture.database
        .select(fixture.database.shoppingListTable)
        .getSingle();
    expect(shoppingList.id, shoppingListId);
    expect(shoppingList.name, 'Courses');
    expect(shoppingList.isArchived, isFalse);
    final Category category = await fixture.database
        .select(fixture.database.categoryTable)
        .getSingle();
    expect(category.shoppingListId, shoppingListId);
    expect(category.name, 'Sans catégorie');
    expect(category.isDefault, isTrue);

    // Le serveur refuse une catégorie dont il ne connaît pas la liste.
    final List<QueuedOperation> operations = await fixture
        .findQueuedOperations();
    expect(
      <String>[
        for (final QueuedOperation operation in operations)
          operation.entityType,
      ],
      <String>['ShoppingList', 'Category'],
    );
    expect(operations.first.actionId, operations.last.actionId);
  });

  test('n’enregistre rien si une des deux créations échoue', () async {
    await expectLater(
      createList(name: ' '),
      throwsA(isA<InvalidSyncedTextException>()),
    );
    expect(await fixture.findQueuedOperations(), isEmpty);

    await createList();
    // Les mêmes ULID : la liste est à recréer, « Sans catégorie » existe déjà.
    await fixture.database.delete(fixture.database.shoppingListTable).go();
    await expectLater(createList(), throwsA(isA<UnwritableEntityException>()));
    expect(
      await fixture.database.select(fixture.database.shoppingListTable).get(),
      isEmpty,
    );
    expect(await fixture.findQueuedOperations(), hasLength(2));
  });
}
