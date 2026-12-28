import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/shopping_list/value_object/category_title.dart';
import 'package:gollist/domain/shopping_list/value_object/item_line.dart';
import 'package:gollist/repository/shopping_list/drift_shopping_list_content_repository.dart';
import 'package:gollist/repository/user/drift_household_member_repository.dart';

import '../../helpers/local_writer_fixture.dart';

void main() {
  const String marieId = '01JFZ9A0000000000000000001';

  late LocalWriterFixture fixture;
  late DriftShoppingListContentRepository contentRepository;

  setUp(() {
    fixture = LocalWriterFixture();
    contentRepository = DriftShoppingListContentRepository(fixture.database);
  });

  tearDown(() async {
    await fixture.close();
  });

  Future<void> createList(
    String id, {
    required String position,
    bool isArchived = false,
  }) async {
    await fixture.localWriter.create(
      entityType: 'ShoppingList',
      entityId: id,
      createdValue: <String, Object?>{
        'name': 'Liste $id',
        'isArchived': isArchived,
        'position': position,
      },
      authorId: marieId,
    );
  }

  Future<void> createCategory(
    String id, {
    required String position,
    String shoppingListId = 'A',
  }) async {
    await fixture.localWriter.create(
      entityType: 'Category',
      entityId: id,
      createdValue: <String, Object?>{
        'shoppingList': shoppingListId,
        'name': 'Catégorie $id',
        'position': position,
        'isDefault': false,
      },
      authorId: marieId,
    );
  }

  Future<void> createItem(
    String id, {
    required String position,
    String shoppingListId = 'A',
  }) async {
    await fixture.localWriter.create(
      entityType: 'Item',
      entityId: id,
      createdValue: <String, Object?>{
        'shoppingList': shoppingListId,
        'category': 'frais',
        'label': 'article $id',
        'isChecked': false,
        'position': position,
      },
      authorId: marieId,
    );
  }

  Future<void> deleteEntity(String entityType, String entityId) async {
    await fixture.localWriter.delete(
      entityType: entityType,
      entityId: entityId,
      authorId: marieId,
    );
  }

  Future<List<String>> findItemIds() async {
    return <String>[
      for (final ItemLine itemLine
          in await contentRepository.watchItemLines('A').first)
        itemLine.itemId,
    ];
  }

  test('donne la première liste ni archivée ni supprimée', () async {
    expect(await contentRepository.watchFirstShoppingList().first, isNull);

    await createList('D', position: 'Z');
    await createList('C', position: 'V');
    await createList('B', position: 'V');
    await createList('A', position: 'A', isArchived: true);
    expect((await contentRepository.watchFirstShoppingList().first)?.id, 'B');

    await deleteEntity('ShoppingList', 'B');
    expect(
      (await contentRepository.watchFirstShoppingList().first)?.name,
      'Liste C',
    );
  });

  test('trie par position puis par id, sans les suppressions ni les autres '
      'listes', () async {
    // « Z » précède « a » dans l’ordre binaire.
    await createItem('3', position: 'a');
    await createItem('2', position: 'Z');
    await createItem('1', position: 'Z');
    await createItem('supprimé', position: 'V');
    await createItem('ailleurs', position: 'V', shoppingListId: 'B');
    await deleteEntity('Item', 'supprimé');
    expect(await findItemIds(), <String>['1', '2', '3']);

    await createCategory('3', position: 'a');
    await createCategory('2', position: 'Z');
    await createCategory('1', position: 'Z');
    await createCategory('supprimée', position: 'V');
    await createCategory('ailleurs', position: 'V', shoppingListId: 'B');
    await deleteEntity('Category', 'supprimée');
    expect(
      <String>[
        for (final CategoryTitle categoryTitle
            in await contentRepository.watchCategoryTitles('A').first)
          categoryTitle.id,
      ],
      <String>['1', '2', '3'],
    );
  });

  test('suit un cochage, puis l’arrivée du nom de son auteur', () async {
    await createItem('1', position: 'V');
    final Future<void> expectation = expectLater(
      contentRepository
          .watchItemLines('A')
          .map(
            (List<ItemLine> itemLines) =>
                '${itemLines.single.isChecked} ${itemLines.single.checkerName}',
          ),
      emitsInOrder(<String>['false null', 'true null', 'true Marie']),
    );
    await pumpEventQueue();

    await fixture.localWriter.updateField(
      entityType: 'Item',
      entityId: '1',
      field: 'isChecked',
      fieldValue: true,
      authorId: marieId,
    );
    await pumpEventQueue();
    await DriftHouseholdMemberRepository(fixture.database).replaceAll(
      const <HouseholdMember>[HouseholdMember(id: marieId, name: 'Marie')],
    );

    await expectation;
  });
}
