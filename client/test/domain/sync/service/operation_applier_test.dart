import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/exception/unknown_sync_entity_type_exception.dart';
import 'package:gollist/domain/sync/exception/unknown_sync_field_exception.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';

import '../../../helpers/local_writer_fixture.dart';
import '../../../helpers/operation_factory.dart';

/// La résolution elle-même est couverte par les scénarios partagés
/// (test/shared/scenario/sync/resolution_in_database_scenario_test.dart).
void main() {
  const String deviceId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
  const String itemId = '01JFZ9B0000000000000000001';
  const String otherListId = '01JFZ9A0000000000000000098';
  const String otherCategoryId = '01JFZ9C0000000000000000098';
  const String marieId = '01JFZ9A0000000000000000001';
  const String paulId = '01JFZ9A0000000000000000002';

  late LocalWriterFixture fixture;
  late OperationFactory operationFactory;

  /// HLC d’autant plus récent que [order] est grand.
  String createHlc(int order) {
    return '${1734567890000 + order}-0000-$deviceId';
  }

  Future<void> apply(Operation operation) async {
    await fixture.operationApplier.apply(operation);
  }

  setUp(() async {
    fixture = LocalWriterFixture();
    operationFactory = OperationFactory();
    await apply(
      operationFactory.create(
        entityType: 'ShoppingList',
        entityId: OperationFactory.shoppingListId,
        hlc: createHlc(1),
      ),
    );
    await apply(
      operationFactory.create(
        entityType: 'Category',
        entityId: OperationFactory.categoryId,
        hlc: createHlc(2),
      ),
    );
  });

  tearDown(() async {
    await fixture.close();
  });

  Future<void> createItem() async {
    await apply(
      operationFactory.create(
        entityType: 'Item',
        entityId: itemId,
        hlc: createHlc(3),
        authorId: marieId,
      ),
    );
  }

  test('range les listes et les catégories, puis les modifie', () async {
    await apply(
      operationFactory.update(
        entityType: 'ShoppingList',
        entityId: OperationFactory.shoppingListId,
        field: 'isArchived',
        value: true,
        hlc: createHlc(4),
      ),
    );
    await apply(
      operationFactory.update(
        entityType: 'Category',
        entityId: OperationFactory.categoryId,
        field: 'position',
        value: 'b0',
        hlc: createHlc(5),
      ),
    );

    final ShoppingList shoppingList = await fixture.database
        .select(fixture.database.shoppingListTable)
        .getSingle();
    final Category category = await fixture.database
        .select(fixture.database.categoryTable)
        .getSingle();
    expect(shoppingList.name, 'Courses');
    expect(shoppingList.isArchived, isTrue);
    expect(shoppingList.isArchivedHlc.toString(), createHlc(4));
    expect(category.shoppingListId, OperationFactory.shoppingListId);
    expect(category.position, 'b0');
    expect(category.isDefault, isFalse);
  });

  test('refuse ce qui se rattache à une liste ou une catégorie inconnue, '
      'ou à la catégorie d’une autre liste', () async {
    await createItem();
    await apply(
      operationFactory.create(
        entityType: 'ShoppingList',
        entityId: otherListId,
        hlc: createHlc(4),
      ),
    );
    await apply(
      operationFactory.create(
        entityType: 'Category',
        entityId: otherCategoryId,
        fieldValues: <String, Object?>{'shoppingList': otherListId},
        hlc: createHlc(5),
      ),
    );

    const String unknownId = '01JFZ9C0000000000000000001';
    await apply(
      operationFactory.create(
        entityType: 'Category',
        entityId: '01JFZ9C0000000000000000002',
        fieldValues: <String, Object?>{'shoppingList': unknownId},
        hlc: createHlc(6),
      ),
    );
    await apply(
      operationFactory.create(
        entityType: 'Item',
        entityId: '01JFZ9B0000000000000000002',
        fieldValues: <String, Object?>{'category': unknownId},
        hlc: createHlc(7),
      ),
    );
    for (final String categoryId in <String>[unknownId, otherCategoryId]) {
      await apply(
        operationFactory.update(
          entityType: 'Item',
          entityId: itemId,
          field: 'category',
          value: categoryId,
          hlc: createHlc(8),
        ),
      );
    }

    final List<Category> categories = await fixture.database
        .select(fixture.database.categoryTable)
        .get();
    expect(categories, hasLength(2));
    final Item item = (await fixture.findItems()).single;
    expect(item.id, itemId);
    expect(item.categoryId, OperationFactory.categoryId);
  });

  test('déduit qui a coché et qui a modifié en dernier, même quand une '
      'modification plus ancienne arrive après', () async {
    await createItem();
    await apply(
      operationFactory.update(
        entityType: 'Item',
        entityId: itemId,
        field: 'isChecked',
        value: true,
        hlc: createHlc(5),
        authorId: paulId,
      ),
    );
    await apply(
      operationFactory.update(
        entityType: 'Item',
        entityId: itemId,
        field: 'label',
        value: '2 L lait',
        hlc: createHlc(4),
        authorId: marieId,
      ),
    );

    final Item item = (await fixture.findItems()).single;
    expect(item.label, '2 L lait');
    expect(item.checkedById, paulId);
    expect(
      item.checkedAt,
      DateTime.fromMillisecondsSinceEpoch(1734567890005, isUtc: true),
    );
    expect(item.updatedById, paulId);
  });

  test('refuse un type ou un champ hors de la liste blanche', () async {
    await createItem();

    await expectLater(
      apply(
        operationFactory.delete(
          entityType: 'User',
          entityId: marieId,
          hlc: createHlc(4),
        ),
      ),
      throwsA(isA<UnknownSyncEntityTypeException>()),
    );
    await expectLater(
      apply(
        operationFactory.update(
          entityType: 'Item',
          entityId: itemId,
          field: 'updatedBy',
          value: paulId,
          hlc: createHlc(5),
        ),
      ),
      throwsA(isA<UnknownSyncFieldException>()),
    );
  });
}
