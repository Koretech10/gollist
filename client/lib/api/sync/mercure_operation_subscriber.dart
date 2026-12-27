import 'dart:async';
import 'dart:convert';

import 'package:gollist/api/json_response_decoder.dart';
import 'package:gollist/api/sync/server_sent_event.dart';
import 'package:gollist/api/sync/server_sent_event_reader.dart';
import 'package:gollist/api/sync/subscription_token.dart';
import 'package:gollist/api/sync/sync_access_checker.dart';
import 'package:gollist/api/sync/sync_headers_factory.dart';
import 'package:gollist/domain/sync/exception/subscription_failed_exception.dart';
import 'package:gollist/domain/sync/service/operation_subscriber.dart';
import 'package:gollist/domain/sync/value_object/recorded_operation.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:http/http.dart' as http;

/// S’abonne au hub Mercure de l’instance : un jeton d’abonnement par
/// `GET /api/subscription-token`, puis le flux SSE de
/// `/.well-known/mercure`.
///
/// Le flux est lu par le client HTTP, y compris dans la PWA : l’EventSource
/// du navigateur ne sait pas envoyer le jeton par en-tête (CLAUDE.md §7).
class MercureOperationSubscriber implements OperationSubscriber {
  MercureOperationSubscriber(this._httpClient);

  static const JsonResponseDecoder _responseDecoder = JsonResponseDecoder();
  static const SyncHeadersFactory _headersFactory = SyncHeadersFactory();
  static const SyncAccessChecker _accessChecker = SyncAccessChecker();

  /// Les autres messages sont ignorés, dont ceux d’un serveur plus récent.
  static const String _operationsEventType = 'operations';

  static const Duration _timeout = Duration(seconds: 30);

  /// Le hub donne un signal de vie toutes les 40 secondes. Un silence plus
  /// long trahit une connexion morte que rien d’autre ne signale, par
  /// exemple après un changement de réseau.
  static const Duration maxSilence = Duration(seconds: 60);

  final http.Client _httpClient;

  @override
  Future<Stream<List<RecordedOperation>>> subscribe(Session session) async {
    final Uri instanceUrl = session.instanceUrl;
    final http.Response tokenResponse = await _requestToken(session);
    _accessChecker.check(tokenResponse, instanceUrl);
    if (tokenResponse.statusCode != 200) {
      throw SubscriptionFailedException.forStatusCode(tokenResponse.statusCode);
    }

    final http.StreamedResponse hubResponse = await _connectToHub(
      instanceUrl: instanceUrl,
      subscriptionToken: _readToken(tokenResponse, instanceUrl),
    );

    // Pas de fonction async* ici : annuler l’écoute ne la réveille pas, et
    // la connexion resterait ouverte jusqu’au message suivant.
    final ServerSentEventReader eventReader = ServerSentEventReader();
    final Stream<ServerSentEvent> events = hubResponse.stream
        .timeout(maxSilence)
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .expand(eventReader.readLine);

    return events
        .where((ServerSentEvent event) => event.type == _operationsEventType)
        .map((ServerSentEvent event) => _readOperations(event, instanceUrl));
  }

  Future<http.Response> _requestToken(Session session) async {
    try {
      return await _httpClient
          .get(
            session.instanceUrl.resolve('/api/subscription-token'),
            headers: _headersFactory.create(session),
          )
          .timeout(_timeout);
    } on Exception {
      // Réseau coupé ou délai dépassé : les types d’exception diffèrent
      // entre Android et le navigateur.
      throw SubscriptionFailedException.forUnreachableInstance(
        session.instanceUrl,
      );
    }
  }

  SubscriptionToken _readToken(http.Response response, Uri instanceUrl) {
    final Object? responseData = _responseDecoder.decode(response);
    if (responseData case {
      'token': final String token,
      'topics': final List<Object?> topics,
    }) {
      return SubscriptionToken(
        token: token,
        topics: topics.whereType<String>().toList(),
      );
    }

    throw SubscriptionFailedException.forUnexpectedResponse(instanceUrl);
  }

  Future<http.StreamedResponse> _connectToHub({
    required Uri instanceUrl,
    required SubscriptionToken subscriptionToken,
  }) async {
    // Une réponse abandonnée garderait sa connexion ouverte.
    final Completer<void> abortion = Completer<void>();
    final http.AbortableRequest hubRequest = http.AbortableRequest(
      'GET',
      instanceUrl
          .resolve('/.well-known/mercure')
          .replace(
            queryParameters: <String, List<String>>{
              'match': subscriptionToken.topics,
            },
          ),
      abortTrigger: abortion.future,
    );
    hubRequest.headers.addAll(<String, String>{
      'Accept': 'text/event-stream',
      'Authorization': 'Bearer ${subscriptionToken.token}',
    });

    final http.StreamedResponse hubResponse;
    try {
      hubResponse = await _httpClient.send(hubRequest).timeout(_timeout);
    } on Exception {
      abortion.complete();
      throw SubscriptionFailedException.forUnreachableInstance(instanceUrl);
    }

    // Même un 401 n’est pas un refus de la session : elle vient d’obtenir
    // ce jeton, que seul le hub refuse.
    if (hubResponse.statusCode != 200) {
      abortion.complete();
      throw SubscriptionFailedException.forStatusCode(hubResponse.statusCode);
    }

    return hubResponse;
  }

  List<RecordedOperation> _readOperations(
    ServerSentEvent event,
    Uri instanceUrl,
  ) {
    try {
      if (jsonDecode(event.data) case {
        'operations': final List<Object?> operationsJson,
      }) {
        return <RecordedOperation>[
          for (final Object? operationJson in operationsJson)
            _readRecordedOperation(operationJson, instanceUrl),
        ];
      }
    } on FormatException {
      // Pas du JSON : illisible comme un contenu inattendu.
    }

    throw SubscriptionFailedException.forUnreadableMessage(instanceUrl);
  }

  RecordedOperation _readRecordedOperation(
    Object? operationJson,
    Uri instanceUrl,
  ) {
    if (operationJson is Map<String, Object?>) {
      try {
        return RecordedOperation.fromJson(operationJson);
      } on Exception {
        // Opération incomplète, genre ou HLC hors format.
        throw SubscriptionFailedException.forUnreadableMessage(instanceUrl);
      }
    }

    throw SubscriptionFailedException.forUnreadableMessage(instanceUrl);
  }
}
