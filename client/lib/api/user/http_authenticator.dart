import 'dart:convert';

import 'package:gollist/api/json_response_decoder.dart';
import 'package:gollist/domain/user/exception/log_in_failed_exception.dart';
import 'package:gollist/domain/user/service/authenticator.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:http/http.dart' as http;

/// Ouvre une session par `POST /api/login`.
class HttpAuthenticator implements Authenticator {
  HttpAuthenticator(this._httpClient);

  static const JsonResponseDecoder _responseDecoder = JsonResponseDecoder();
  static const Duration _timeout = Duration(seconds: 15);

  final http.Client _httpClient;

  @override
  Future<Session> logIn({
    required Uri instanceUrl,
    required String username,
    required String password,
  }) async {
    final http.Response response = await _sendCredentials(
      instanceUrl: instanceUrl,
      username: username,
      password: password,
    );
    final Object? responseData = _responseDecoder.decode(response);

    if (response.statusCode == 401) {
      if (responseData case {'detail': final String refusalReason}) {
        throw LogInFailedException.forRefusal(refusalReason);
      }
    }
    if (response.statusCode != 200) {
      throw LogInFailedException.forStatusCode(response.statusCode);
    }

    if (responseData case {
      'token': final String token,
      'user': {'id': final String userId, 'name': final String userName},
    }) {
      return Session(
        instanceUrl: instanceUrl,
        token: token,
        userId: userId,
        userName: userName,
      );
    }

    throw LogInFailedException.forUnexpectedResponse(instanceUrl);
  }

  Future<http.Response> _sendCredentials({
    required Uri instanceUrl,
    required String username,
    required String password,
  }) async {
    try {
      return await _httpClient
          .post(
            instanceUrl.resolve('/api/login'),
            headers: const <String, String>{
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(<String, String>{
              'username': username,
              'password': password,
            }),
          )
          .timeout(_timeout);
    } on Exception {
      // Réseau coupé, nom inconnu, certificat refusé ou délai dépassé : les
      // types d’exception diffèrent entre Android et le navigateur.
      throw LogInFailedException.forUnreachableInstance(instanceUrl);
    }
  }
}
