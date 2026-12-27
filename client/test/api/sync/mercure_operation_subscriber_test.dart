import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/api/sync/mercure_operation_subscriber.dart';
import 'package:gollist/domain/sync/exception/outdated_application_exception.dart';
import 'package:gollist/domain/sync/exception/subscription_failed_exception.dart';
import 'package:gollist/domain/sync/value_object/recorded_operation.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../helpers/operation_factory.dart';

void main() {
  const String hlc = '1734567890124-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
  const String tokenBody =
      '{"token":"jeton du hub","expiresAt":"2026-12-27T21:19:32+00:00",'
      '"topics":["/api/operations","/api/users/01JFZ/notifications"]}';
  final Session session = Session(
    instanceUrl: Uri.parse('https://gollist.exemple.fr'),
    token: 'jeton',
    userId: '01JFZ9A0000000000000000001',
    userName: 'Marie',
  );

  late StreamController<List<int>> hubStream;
  late List<http.BaseRequest> sentRequests;

  setUp(() {
    hubStream = StreamController<List<int>>();
    sentRequests = <http.BaseRequest>[];
  });

  /// S’abonne à une instance qui répond par ces codes et ce jeton.
  Future<Stream<List<RecordedOperation>>> subscribe({
    int tokenStatusCode = 200,
    String tokenResponseBody = tokenBody,
    int hubStatusCode = 200,
  }) {
    final MockClient httpClient = MockClient.streaming((
      http.BaseRequest request,
      http.ByteStream _,
    ) async {
      sentRequests.add(request);
      if (request.url.path == '/api/subscription-token') {
        return http.StreamedResponse(
          Stream<List<int>>.value(utf8.encode(tokenResponseBody)),
          tokenStatusCode,
        );
      }

      return http.StreamedResponse(hubStream.stream, hubStatusCode);
    });

    return MercureOperationSubscriber(httpClient).subscribe(session);
  }

  String createOperationsMessage(String label) {
    final Map<String, Object?> operationJson = OperationFactory()
        .update(
          entityType: 'Item',
          entityId: '01JFZ9B0000000000000000001',
          field: 'label',
          value: label,
          hlc: hlc,
        )
        .toJson();

    final String messageData = jsonEncode(<String, Object>{
      'operations': <Map<String, Object?>>[
        <String, Object?>{...operationJson, 'serverSequence': 42},
      ],
    });

    return 'event: operations\nid: urn:uuid:1\ndata: $messageData\n\n';
  }

  test('demande un jeton, puis s’abonne à ses sujets sans le mettre dans '
      'l’adresse', () async {
    await subscribe();

    expect(sentRequests, hasLength(2));
    expect(sentRequests.first.headers['Authorization'], 'Bearer jeton');
    expect(sentRequests.first.headers['Gollist-Protocol-Version'], '1');
    final http.BaseRequest hubRequest = sentRequests.last;
    expect(hubRequest.url.origin, 'https://gollist.exemple.fr');
    expect(hubRequest.url.path, '/.well-known/mercure');
    expect(hubRequest.url.queryParametersAll, <String, List<String>>{
      'match': <String>['/api/operations', '/api/users/01JFZ/notifications'],
    });
    expect(hubRequest.headers['Authorization'], 'Bearer jeton du hub');
  });

  test('lit un lot, même coupé au milieu d’un caractère', () async {
    final Stream<List<RecordedOperation>> publishedBatches = await subscribe();
    final List<int> messageBytes = utf8.encode(
      ':\nevent: notifications\ndata: {}\n\n${createOperationsMessage('pâtes')}',
    );
    final int middleOfAccent = messageBytes.indexOf(0xC3) + 1;
    hubStream
      ..add(messageBytes.sublist(0, middleOfAccent))
      ..add(messageBytes.sublist(middleOfAccent));

    final RecordedOperation recordedOperation =
        (await publishedBatches.first).single;

    expect(recordedOperation.serverSequence, 42);
    expect(recordedOperation.operation.value, 'pâtes');
  });

  test('signale un message illisible', () async {
    for (final String unreadableData in <String>[
      '{"operations":',
      '{}',
      '{"operations":[{"id":"1"}]}',
      '{"operations":["1"]}',
    ]) {
      hubStream = StreamController<List<int>>();
      final Stream<List<RecordedOperation>> publishedBatches =
          await subscribe();
      hubStream.add(
        utf8.encode('event: operations\ndata: $unreadableData\n\n'),
      );

      await expectLater(
        publishedBatches.first,
        throwsA(isA<SubscriptionFailedException>()),
        reason: unreadableData,
      );
    }
  });

  test('ferme la connexion dès que l’écoute est annulée', () async {
    final StreamSubscription<List<RecordedOperation>> subscription =
        (await subscribe()).listen(null);
    expect(hubStream.hasListener, isTrue);

    await subscription.cancel();

    expect(hubStream.hasListener, isFalse);
  });

  testWidgets('tient une connexion muette pour morte, pas une connexion qui '
      'donne signe de vie', (WidgetTester tester) async {
    // Créé ici pour suivre l’horloge factice du test.
    hubStream = StreamController<List<int>>();
    Object? connectionError;
    final StreamSubscription<List<RecordedOperation>> subscription =
        (await subscribe()).listen(
          null,
          onError: (Object error) => connectionError = error,
        );

    for (int beat = 0; beat < 3; beat++) {
      await tester.pump(const Duration(seconds: 40));
      hubStream.add(utf8.encode(':\n'));
      await tester.pump();
    }
    expect(connectionError, isNull);

    await tester.pump(MercureOperationSubscriber.maxSilence);
    expect(connectionError, isA<TimeoutException>());
    unawaited(subscription.cancel());
  });

  test('distingue une session refusée et une application trop ancienne', () {
    expect(
      subscribe(tokenStatusCode: 401),
      throwsA(isA<SessionRefusedException>()),
    );
    expect(
      subscribe(tokenStatusCode: 426),
      throwsA(isA<OutdatedApplicationException>()),
    );
  });

  test('signale une erreur, une réponse illisible ou un refus du hub', () {
    expect(
      subscribe(tokenStatusCode: 502),
      throwsA(isA<SubscriptionFailedException>()),
    );
    expect(
      subscribe(tokenResponseBody: '<html></html>'),
      throwsA(isA<SubscriptionFailedException>()),
    );
    expect(
      subscribe(hubStatusCode: 401),
      throwsA(isA<SubscriptionFailedException>()),
    );
  });
}
