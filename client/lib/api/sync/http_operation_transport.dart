import 'dart:convert';

import 'package:gollist/api/json_response_decoder.dart';
import 'package:gollist/domain/sync/exception/push_failed_exception.dart';
import 'package:gollist/domain/sync/service/operation_transport.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:http/http.dart' as http;

/// Envoie les opérations par `POST /api/operations`.
class HttpOperationTransport implements OperationTransport {
  HttpOperationTransport(this._httpClient);

  static const JsonResponseDecoder _responseDecoder = JsonResponseDecoder();
  static const Duration _timeout = Duration(seconds: 30);

  final http.Client _httpClient;

  @override
  Future<Set<String>> push({
    required Session session,
    required List<Operation> operations,
  }) async {
    final http.Response response = await _sendBatch(
      session: session,
      operations: operations,
    );

    if (response.statusCode == 401) {
      throw SessionRefusedException.forInstance(session.instanceUrl);
    }
    if (response.statusCode != 200) {
      throw PushFailedException.forStatusCode(response.statusCode);
    }

    return _readConfirmedOperationIds(response, session.instanceUrl);
  }

  Future<http.Response> _sendBatch({
    required Session session,
    required List<Operation> operations,
  }) async {
    try {
      return await _httpClient
          .post(
            session.instanceUrl.resolve('/api/operations'),
            headers: <String, String>{
              'Accept': 'application/json',
              'Authorization': 'Bearer ${session.token}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(<String, Object>{
              'operations': <Map<String, Object?>>[
                for (final Operation operation in operations)
                  operation.toJson(),
              ],
            }),
          )
          .timeout(_timeout);
    } on Exception {
      // Réseau coupé ou délai dépassé : les types d’exception diffèrent
      // entre Android et le navigateur.
      throw PushFailedException.forUnreachableInstance(session.instanceUrl);
    }
  }

  Set<String> _readConfirmedOperationIds(
    http.Response response,
    Uri instanceUrl,
  ) {
    final Object? responseData = _responseDecoder.decode(response);
    if (responseData case {'operations': final List<Object?> receipts}) {
      final Set<String> confirmedOperationIds = <String>{};
      for (final Object? receipt in receipts) {
        if (receipt case {'id': final String operationId}) {
          confirmedOperationIds.add(operationId);
        }
      }

      return confirmedOperationIds;
    }

    throw PushFailedException.forUnexpectedResponse(instanceUrl);
  }
}
