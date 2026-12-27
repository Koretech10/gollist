import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/exception/push_failed_exception.dart';
import 'package:gollist/domain/sync/service/operation_queue_sender.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/repository/sync/drift_operation_queue_repository.dart';

import '../../../helpers/fake_operation_server.dart';
import '../../../helpers/local_writer_fixture.dart';

void main() {
  const String itemId = '01JFZ9B0000000000000000001';
  const String authorId = '01JFZ9A0000000000000000001';
  const String otherAuthorId = '01JFZ9A0000000000000000002';
  final Session session = Session(
    instanceUrl: Uri.parse('https://gollist.exemple.fr'),
    token: 'jeton',
    userId: authorId,
    userName: 'Marie',
  );

  late LocalWriterFixture fixture;
  late FakeOperationServer server;
  late OperationQueueSender sender;

  setUp(() {
    fixture = LocalWriterFixture();
    server = FakeOperationServer();
    sender = OperationQueueSender(
      operationQueueRepository: DriftOperationQueueRepository(fixture.database),
      operationTransport: server,
    );
  });

  tearDown(() async {
    await fixture.close();
  });

  Future<void> updateLabel(String label, {String author = authorId}) async {
    await fixture.localWriter.updateField(
      entityType: 'Item',
      entityId: itemId,
      field: 'label',
      fieldValue: label,
      authorId: author,
    );
  }

  /// Une création, puis des modifications du même article.
  Future<void> queueOperations(int operationCount) async {
    await fixture.localWriter.create(
      entityType: 'Item',
      entityId: itemId,
      createdValue: const <String, Object?>{
        'shoppingList': '01JFZ9C0000000000000000001',
        'category': '01JFZ9D0000000000000000001',
        'label': '0 L lait',
        'isChecked': false,
        'position': 'V',
      },
      authorId: authorId,
    );
    for (int quantity = 1; quantity < operationCount; quantity++) {
      await updateLabel('$quantity L lait');
    }
  }

  Future<List<String>> findQueuedIds() async {
    return <String>[
      for (final QueuedOperation queuedOperation
          in await fixture.findQueuedOperations())
        queuedOperation.id,
    ];
  }

  List<String> getRecordedIds() {
    return <String>[
      for (final Operation operation in server.recordedOperations) operation.id,
    ];
  }

  test('envoie 1 000 opérations dans l’ordre malgré les coupures, sans perte '
      'ni doublon', () async {
    await queueOperations(1000);
    final List<String> queuedIds = await findQueuedIds();
    expect(queuedIds, hasLength(1000));

    // Coupé avant l’envoi, puis deux fois entre l’enregistrement par le
    // serveur et sa réponse.
    server.isReachable = false;
    await expectLater(
      sender.send(session),
      throwsA(isA<PushFailedException>()),
    );
    expect(await findQueuedIds(), queuedIds);

    server.isReachable = true;
    server.pushesWithLostResponse = <int>{3, 5};
    await expectLater(
      sender.send(session),
      throwsA(isA<PushFailedException>()),
    );
    expect(await findQueuedIds(), queuedIds.sublist(200));
    await expectLater(
      sender.send(session),
      throwsA(isA<PushFailedException>()),
    );
    await sender.send(session);

    expect(getRecordedIds(), queuedIds);
    expect(await findQueuedIds(), isEmpty);
  });

  test('envoie les valeurs telles qu’elles ont été écrites', () async {
    await queueOperations(2);
    await fixture.localWriter.delete(
      entityType: 'Item',
      entityId: itemId,
      authorId: authorId,
    );

    await sender.send(session);

    final [Operation creation, Operation update, Operation deletion] =
        server.recordedOperations;
    expect(creation.value, <String, Object?>{
      'shoppingList': '01JFZ9C0000000000000000001',
      'category': '01JFZ9D0000000000000000001',
      'label': '0 L lait',
      'isChecked': false,
      'position': 'V',
    });
    expect(creation.previousHlc, isNull);
    expect(update.field, 'label');
    expect(update.value, '1 L lait');
    expect(update.previousHlc, creation.hlc);
    expect(deletion.value, isNull);
    expect(deletion.previousHlc, update.hlc);
  });

  test('garde les opérations d’un autre compte', () async {
    await queueOperations(1);
    await updateLabel('2 L lait', author: otherAuthorId);

    await sender.send(session);

    expect(server.recordedOperations, hasLength(1));
    final [QueuedOperation remainingOperation] = await fixture
        .findQueuedOperations();
    expect(remainingOperation.authorId, otherAuthorId);
  });

  test('garde la file quand la session est refusée', () async {
    await queueOperations(2);
    server.acceptsSession = false;

    await expectLater(
      sender.send(session),
      throwsA(isA<SessionRefusedException>()),
    );

    expect(await findQueuedIds(), hasLength(2));
  });
}
