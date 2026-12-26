import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/exception/unknown_sync_entity_type_exception.dart';
import 'package:gollist/domain/sync/exception/unknown_sync_field_exception.dart';
import 'package:gollist/domain/sync/exception/unwritable_entity_exception.dart';
import 'package:gollist/domain/sync/service/local_writer.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/repository/sync/drift_last_hlc_repository.dart';

import '../../../helpers/failing_operation_queue_repository.dart';
import '../../../helpers/local_writer_fixture.dart';

void main() {
  const String itemId = '01JFZ9B0000000000000000001';
  const String authorId = '01JFZ9A0000000000000000001';
  const Map<String, Object?> createdValue = <String, Object?>{
    'shoppingList': '01JFZ9C0000000000000000001',
    'category': '01JFZ9D0000000000000000001',
    'label': '2 L lait',
    'isChecked': false,
    'position': 'V',
  };

  late LocalWriterFixture fixture;

  setUp(() {
    fixture = LocalWriterFixture();
  });

  tearDown(() async {
    await fixture.close();
  });

  Future<void> createItem({String id = itemId}) async {
    await fixture.localWriter.create(
      entityType: 'Item',
      entityId: id,
      createdValue: createdValue,
      authorId: authorId,
    );
  }

  Future<void> updateLabel(LocalWriter localWriter, String label) async {
    await localWriter.updateField(
      entityType: 'Item',
      entityId: itemId,
      field: 'label',
      fieldValue: label,
      authorId: authorId,
    );
  }

  Future<void> deleteItem(LocalWriter localWriter) async {
    await localWriter.delete(
      entityType: 'Item',
      entityId: itemId,
      authorId: authorId,
    );
  }

  Future<Hlc?> findLastHlc() async {
    return DriftLastHlcRepository(fixture.database).findLastHlc();
  }

  group('une écriture interrompue ne laisse aucune trace :', () {
    test('création', () async {
      final LocalWriter interruptedWriter = fixture.createLocalWriter(
        FailingOperationQueueRepository(),
      );

      await expectLater(
        interruptedWriter.create(
          entityType: 'Item',
          entityId: itemId,
          createdValue: createdValue,
          authorId: authorId,
        ),
        throwsStateError,
      );

      expect(await fixture.findItems(), isEmpty);
      expect(await fixture.findQueuedOperations(), isEmpty);
      expect(await findLastHlc(), isNull);
    });

    test('modification et suppression', () async {
      await createItem();
      final List<Item> itemsBefore = await fixture.findItems();
      final Hlc? lastHlcBefore = await findLastHlc();
      final LocalWriter interruptedWriter = fixture.createLocalWriter(
        FailingOperationQueueRepository(),
      );

      await expectLater(
        updateLabel(interruptedWriter, '3 L lait'),
        throwsStateError,
      );
      await expectLater(deleteItem(interruptedWriter), throwsStateError);

      expect(await fixture.findItems(), itemsBefore);
      expect(await fixture.findQueuedOperations(), hasLength(1));
      expect(await findLastHlc(), lastHlcBefore);
    });

    test('état local refusé', () async {
      // Sans libellé, l’écriture de l’article échoue.
      await expectLater(
        fixture.localWriter.create(
          entityType: 'Item',
          entityId: itemId,
          createdValue: const <String, Object?>{'isChecked': false},
          authorId: authorId,
        ),
        throwsA(isA<TypeError>()),
      );

      expect(await fixture.findItems(), isEmpty);
      expect(await fixture.findQueuedOperations(), isEmpty);
      expect(await findLastHlc(), isNull);
    });
  });

  test('chaque opération porte le HLC de la valeur qu’elle remplace', () async {
    await createItem();
    await updateLabel(fixture.localWriter, '3 L lait');
    await updateLabel(fixture.localWriter, '4 L lait');
    await deleteItem(fixture.localWriter);

    final List<QueuedOperation> operations = await fixture
        .findQueuedOperations();
    expect(operations, hasLength(4));
    expect(operations[0].previousHlc, isNull);
    for (int index = 1; index < operations.length; index++) {
      expect(operations[index].previousHlc, operations[index - 1].hlc);
    }
    expect(await findLastHlc(), operations.last.hlc);
  });

  test('l’opération et le champ modifié portent le même HLC', () async {
    await createItem();
    await updateLabel(fixture.localWriter, '3 L lait');

    final Item item = (await fixture.findItems()).single;
    final List<QueuedOperation> operations = await fixture
        .findQueuedOperations();
    expect(item.labelHlc, operations[1].hlc);
    expect(item.positionHlc, operations[0].hlc);
  });

  test('deux écritures simultanées ont chacune leur HLC', () async {
    await Future.wait(<Future<void>>[
      createItem(),
      createItem(id: '01JFZ9B0000000000000000002'),
    ]);

    final List<QueuedOperation> operations = await fixture
        .findQueuedOperations();
    expect(operations, hasLength(2));
    expect(operations[0].hlc.compareTo(operations[1].hlc), lessThan(0));
  });

  test('n’enregistre rien quand la valeur ne change pas', () async {
    await createItem();

    await updateLabel(fixture.localWriter, '2 L lait');

    expect(await fixture.findQueuedOperations(), hasLength(1));
  });

  test('ne modifie ni ne supprime une entité inconnue', () async {
    await expectLater(
      updateLabel(fixture.localWriter, '3 L lait'),
      throwsA(isA<UnwritableEntityException>()),
    );
    await expectLater(
      deleteItem(fixture.localWriter),
      throwsA(isA<UnwritableEntityException>()),
    );

    expect(await fixture.findItems(), isEmpty);
    expect(await fixture.findQueuedOperations(), isEmpty);
  });

  test(
    'une entité supprimée ne se modifie plus et ne réapparaît pas',
    () async {
      await createItem();
      await deleteItem(fixture.localWriter);

      await expectLater(
        updateLabel(fixture.localWriter, '3 L lait'),
        throwsA(isA<UnwritableEntityException>()),
      );
      await expectLater(
        deleteItem(fixture.localWriter),
        throwsA(isA<UnwritableEntityException>()),
      );
      await expectLater(
        createItem(),
        throwsA(isA<UnwritableEntityException>()),
      );

      expect((await fixture.findItems()).single.deletedHlc, isNotNull);
      expect(await fixture.findQueuedOperations(), hasLength(2));
    },
  );

  test('ne crée pas deux fois la même entité', () async {
    await createItem();

    await expectLater(createItem(), throwsA(isA<UnwritableEntityException>()));

    expect(await fixture.findQueuedOperations(), hasLength(1));
  });

  test('refuse un type ou un champ hors de la liste blanche', () async {
    await createItem();

    await expectLater(
      fixture.localWriter.delete(
        entityType: 'User',
        entityId: itemId,
        authorId: authorId,
      ),
      throwsA(isA<UnknownSyncEntityTypeException>()),
    );
    await expectLater(
      fixture.localWriter.updateField(
        entityType: 'Item',
        entityId: itemId,
        field: 'checkedBy',
        fieldValue: authorId,
        authorId: authorId,
      ),
      throwsA(isA<UnknownSyncFieldException>()),
    );
  });
}
