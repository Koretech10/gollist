import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/api/sync/http_operation_transport.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/exception/catch_up_failed_exception.dart';
import 'package:gollist/domain/sync/exception/full_resync_required_exception.dart';
import 'package:gollist/domain/sync/exception/outdated_application_exception.dart';
import 'package:gollist/domain/sync/exception/push_failed_exception.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/sync/value_object/operation_catch_up.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const String deviceId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
  final Session session = Session(
    instanceUrl: Uri.parse('https://gollist.exemple.fr'),
    token: 'jeton',
    userId: '01JFZ9A0000000000000000001',
    userName: 'Marie',
  );
  final Operation operation = Operation(
    id: '01JFZ9E0000000000000000001',
    actionId: '01JFZ9F0000000000000000001',
    authorId: session.userId,
    kind: OperationKind.update,
    entityType: 'Item',
    entityId: '01JFZ9B0000000000000000001',
    field: 'isChecked',
    value: true,
    hlc: Hlc.fromString('1734567890124-0000-$deviceId'),
    previousHlc: Hlc.fromString('1734567890123-0000-$deviceId'),
  );

  Future<Set<String>> push(MockClientHandler respond) {
    return HttpOperationTransport(MockClient(respond))
        .push(session: session, operations: <Operation>[operation]);
  }

  test('envoie le lot au format du protocole et lit les accusés', () async {
    late http.Request sentRequest;

    final Set<String> confirmedOperationIds = await push((
      http.Request request,
    ) async {
      sentRequest = request;
      return http.Response(
        '{"operations":[{"id":"${operation.id}","serverSequence":7}]}',
        200,
      );
    });

    expect(confirmedOperationIds, <String>{operation.id});
    expect(sentRequest.method, 'POST');
    expect(
      sentRequest.url.toString(),
      'https://gollist.exemple.fr/api/operations',
    );
    expect(sentRequest.headers['Authorization'], 'Bearer jeton');
    expect(sentRequest.headers['Gollist-Protocol-Version'], '1');
    expect(jsonDecode(sentRequest.body), <String, Object>{
      'operations': <Map<String, Object?>>[
        <String, Object?>{
          'id': '01JFZ9E0000000000000000001',
          'actionId': '01JFZ9F0000000000000000001',
          'deviceId': deviceId,
          'author': '01JFZ9A0000000000000000001',
          'kind': 'update',
          'entityType': 'Item',
          'entityId': '01JFZ9B0000000000000000001',
          'field': 'isChecked',
          'value': true,
          'hlc': '1734567890124-0000-$deviceId',
          'previousHlc': '1734567890123-0000-$deviceId',
        },
      ],
    });
  });

  test('signale une session refusée, sans citer le jeton', () async {
    await expectLater(
      push((http.Request _) async => http.Response('{}', 401)),
      throwsA(
        isA<SessionRefusedException>().having(
          (SessionRefusedException exception) => exception.toString(),
          'texte',
          isNot(contains('jeton')),
        ),
      ),
    );
  });

  test('signale une erreur, une réponse illisible ou une coupure', () async {
    final List<MockClientHandler> failingHandlers = <MockClientHandler>[
      (http.Request _) async => http.Response('{}', 422),
      (http.Request _) async => http.Response('<html>', 502),
      (http.Request _) async => http.Response('<html></html>', 200),
      (http.Request _) async => throw http.ClientException('coupé'),
    ];

    for (final MockClientHandler failingHandler in failingHandlers) {
      await expectLater(
        push(failingHandler),
        throwsA(isA<PushFailedException>()),
      );
    }
  });

  Future<OperationCatchUp> catchUp(MockClientHandler respond) {
    return HttpOperationTransport(MockClient(respond))
        .catchUp(session: session, lastKnownSequence: 41);
  }

  test('demande le rattrapage et lit la page reçue', () async {
    late http.Request sentRequest;

    final OperationCatchUp operationCatchUp = await catchUp((
      http.Request request,
    ) async {
      sentRequest = request;
      return http.Response(
        jsonEncode(<String, Object>{
          'operations': <Map<String, Object?>>[
            <String, Object?>{...operation.toJson(), 'serverSequence': 42},
          ],
          'hasMore': true,
        }),
        200,
      );
    });

    expect(sentRequest.method, 'GET');
    expect(
      sentRequest.url.toString(),
      'https://gollist.exemple.fr/api/operations?since=41',
    );
    expect(sentRequest.headers['Authorization'], 'Bearer jeton');
    expect(sentRequest.headers['Gollist-Protocol-Version'], '1');
    expect(operationCatchUp.hasMore, isTrue);
    expect(operationCatchUp.operations.single.serverSequence, 42);
    expect(
      operationCatchUp.operations.single.operation.toJson(),
      operation.toJson(),
    );
  });

  test('signale une application trop ancienne pour le serveur', () async {
    await expectLater(
      push((http.Request _) async => http.Response('{}', 426)),
      throwsA(isA<OutdatedApplicationException>()),
    );
    await expectLater(
      catchUp((http.Request _) async => http.Response('{}', 426)),
      throwsA(isA<OutdatedApplicationException>()),
    );
  });

  test('distingue une session refusée et un journal trop court', () async {
    await expectLater(
      catchUp((http.Request _) async => http.Response('{}', 401)),
      throwsA(isA<SessionRefusedException>()),
    );
    await expectLater(
      catchUp((http.Request _) async => http.Response('{}', 410)),
      throwsA(isA<FullResyncRequiredException>()),
    );
  });

  test('signale un rattrapage en erreur, illisible ou coupé', () async {
    http.Response respondWithOperation(Map<String, Object?> changes) {
      return http.Response(
        jsonEncode(<String, Object>{
          'operations': <Map<String, Object?>>[
            <String, Object?>{
              ...operation.toJson(),
              'serverSequence': 42,
              ...changes,
            },
          ],
          'hasMore': false,
        }),
        200,
      );
    }

    final List<MockClientHandler> failingHandlers = <MockClientHandler>[
      (http.Request _) async => http.Response('<html>', 502),
      (http.Request _) async => http.Response('<html></html>', 200),
      (http.Request _) async => throw http.ClientException('coupé'),
      for (final Map<String, Object?> changes in <Map<String, Object?>>[
        <String, Object?>{'serverSequence': null},
        <String, Object?>{'kind': 'merge'},
        <String, Object?>{'hlc': 'hier'},
        <String, Object?>{'field': null},
        <String, Object?>{'kind': 'create', 'value': true},
      ])
        (http.Request _) async => respondWithOperation(changes),
    ];

    for (final MockClientHandler failingHandler in failingHandlers) {
      await expectLater(
        catchUp(failingHandler),
        throwsA(isA<CatchUpFailedException>()),
      );
    }
  });
}
