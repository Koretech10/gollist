import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/exception/unknown_operation_kind_exception.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

void main() {
  const String deviceId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
  final Hlc firstHlc = Hlc.fromString('1734567890123-0000-$deviceId');
  final Hlc secondHlc = Hlc.fromString('1734567890123-0001-$deviceId');

  late GollistDatabase database;

  setUp(() {
    database = GollistDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> insertOperation({required String id, required Hlc hlc}) async {
    await database
        .into(database.operationQueueTable)
        .insert(
          OperationQueueTableCompanion.insert(
            id: id,
            actionId: 'action',
            authorId: 'author',
            kind: OperationKind.update,
            entityType: 'Item',
            entityId: 'item',
            field: const Value<String?>('isChecked'),
            value: const Value<String?>('true'),
            hlc: hlc,
          ),
        );
  }

  test('relit une date en UTC, à la milliseconde près', () async {
    final DateTime checkedAt = DateTime.utc(2026, 10, 25, 0, 30, 0, 123);
    await database
        .into(database.itemTable)
        .insert(
          ItemTableCompanion.insert(
            id: 'item',
            shoppingListId: 'list',
            categoryId: 'category',
            categoryHlc: firstHlc,
            label: '2 L lait',
            labelHlc: firstHlc,
            isChecked: true,
            isCheckedHlc: secondHlc,
            checkedById: const Value<String?>('user'),
            checkedAt: Value<DateTime?>(checkedAt),
            updatedById: 'user',
            position: 'V',
            positionHlc: firstHlc,
          ),
        );

    final Item item = await database.select(database.itemTable).getSingle();

    expect(item.checkedAt, checkedAt);
    expect(item.isCheckedHlc, secondHlc);
    expect(item.deletedHlc, isNull);
  });

  test('trie les positions dans l’ordre binaire', () async {
    for (final String position in <String>['a', 'B', 'V', '0V']) {
      await database
          .into(database.categoryTable)
          .insert(
            CategoryTableCompanion.insert(
              id: 'category-$position',
              shoppingListId: 'list',
              name: position,
              nameHlc: firstHlc,
              position: position,
              positionHlc: firstHlc,
              isDefault: false,
            ),
          );
    }

    final List<Category> categories =
        await (database.select(database.categoryTable)
              ..orderBy(<OrderClauseGenerator<$CategoryTableTable>>[
                ($CategoryTableTable category) =>
                    OrderingTerm.asc(category.position),
              ]))
            .get();

    expect(
      <String>[for (final Category category in categories) category.position],
      <String>['0V', 'B', 'V', 'a'],
    );
  });

  test('relit le genre d’une opération par sa valeur du protocole', () async {
    await insertOperation(id: 'operation', hlc: firstHlc);

    final QueuedOperation operation = await database
        .select(database.operationQueueTable)
        .getSingle();

    expect(operation.kind, OperationKind.update);
    expect(operation.hlc, firstHlc);
  });

  test('refuse un genre d’opération inconnu', () {
    expect(
      () => OperationKind.fromValue('merge'),
      throwsA(isA<UnknownOperationKindException>()),
    );
  });

  test('refuse deux opérations du même HLC dans la file', () async {
    await insertOperation(id: 'first', hlc: firstHlc);

    await expectLater(
      insertOperation(id: 'second', hlc: firstHlc),
      throwsA(isA<SqliteException>()),
    );
  });
}
