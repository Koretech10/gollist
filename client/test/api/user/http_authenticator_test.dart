import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/api/user/http_authenticator.dart';
import 'package:gollist/domain/user/exception/log_in_failed_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final Uri instanceUrl = Uri.parse('https://gollist.exemple.fr');

  Future<Session> logIn(MockClientHandler respond) {
    return HttpAuthenticator(MockClient(respond)).logIn(
      instanceUrl: instanceUrl,
      username: 'marie',
      password: 'mot de passe',
    );
  }

  http.Response createResponse(
    int statusCode,
    Object? responseData, {
    String contentType = 'application/json',
  }) {
    return http.Response.bytes(
      utf8.encode(jsonEncode(responseData)),
      statusCode,
      headers: <String, String>{'content-type': contentType},
    );
  }

  Matcher throwsLogInFailure(String expectedMessage) {
    return throwsA(
      isA<LogInFailedException>().having(
        (LogInFailedException exception) => exception.message,
        'message',
        expectedMessage,
      ),
    );
  }

  test('envoie les identifiants et renvoie la session ouverte', () async {
    late http.Request sentRequest;

    final Session session = await logIn((http.Request request) async {
      sentRequest = request;
      return createResponse(200, <String, Object>{
        'token': 'jeton',
        'user': <String, String>{
          'id': '01JFZ0000000000000000MAR1E',
          'name': 'Zoé',
        },
      });
    });

    expect(sentRequest.method, 'POST');
    expect(sentRequest.url.toString(), 'https://gollist.exemple.fr/api/login');
    expect(jsonDecode(sentRequest.body), <String, String>{
      'username': 'marie',
      'password': 'mot de passe',
    });
    expect(session.instanceUrl, instanceUrl);
    expect(session.token, 'jeton');
    expect(session.userId, '01JFZ0000000000000000MAR1E');
    expect(session.userName, 'Zoé');
  });

  test('reprend le motif de refus de l’instance, accents compris', () async {
    await expectLater(
      logIn(
        (http.Request _) async => createResponse(401, <String, String>{
          'detail': 'Ce compte est désactivé.',
        }, contentType: 'application/problem+json'),
      ),
      throwsLogInFailure('Ce compte est désactivé.'),
    );
  });

  test('signale une erreur du serveur', () async {
    await expectLater(
      logIn((http.Request _) async => http.Response('<html>', 502)),
      throwsLogInFailure('L’instance a répondu par une erreur (502).'),
    );
  });

  test('signale une adresse qui n’est pas une instance Gollist', () async {
    final List<http.Response> foreignResponses = <http.Response>[
      http.Response('<html></html>', 200),
      createResponse(200, <String, String>{'token': 'jeton'}),
    ];

    for (final http.Response foreignResponse in foreignResponses) {
      await expectLater(
        logIn((http.Request _) async => foreignResponse),
        throwsLogInFailure(
          'gollist.exemple.fr ne répond pas comme une instance Gollist.',
        ),
      );
    }
  });

  test('signale une instance injoignable', () async {
    await expectLater(
      logIn((http.Request _) async => throw http.ClientException('coupé')),
      throwsLogInFailure(
        'Impossible de joindre gollist.exemple.fr. '
        'Vérifiez l’adresse et la connexion au réseau.',
      ),
    );
  });
}
