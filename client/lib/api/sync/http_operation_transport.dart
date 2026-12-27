import 'dart:convert';

import 'package:gollist/api/json_response_decoder.dart';
import 'package:gollist/domain/sync/exception/catch_up_failed_exception.dart';
import 'package:gollist/domain/sync/exception/full_resync_required_exception.dart';
import 'package:gollist/domain/sync/exception/outdated_application_exception.dart';
import 'package:gollist/domain/sync/exception/push_failed_exception.dart';
import 'package:gollist/domain/sync/service/operation_transport.dart';
import 'package:gollist/domain/sync/util/protocol_version.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/sync/value_object/operation_catch_up.dart';
import 'package:gollist/domain/sync/value_object/recorded_operation.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:http/http.dart' as http;

/// Envoie les opérations par `POST /api/operations` et reçoit celles des
/// autres par `GET /api/operations`.
class HttpOperationTransport implements OperationTransport {
  HttpOperationTransport(this._httpClient);

  static const JsonResponseDecoder _responseDecoder = JsonResponseDecoder();
  static const String _protocolVersionHeader = 'Gollist-Protocol-Version';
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

    _checkAccess(response, session.instanceUrl);
    if (response.statusCode != 200) {
      throw PushFailedException.forStatusCode(response.statusCode);
    }

    return _readConfirmedOperationIds(response, session.instanceUrl);
  }

  @override
  Future<OperationCatchUp> catchUp({
    required Session session,
    required int lastKnownSequence,
  }) async {
    final http.Response response = await _requestCatchUp(
      session: session,
      lastKnownSequence: lastKnownSequence,
    );

    _checkAccess(response, session.instanceUrl);
    switch (response.statusCode) {
      case 200:
        return _readOperationCatchUp(response, session.instanceUrl);
      case 410:
        throw FullResyncRequiredException.forLastKnownSequence(
          lastKnownSequence,
        );
    }

    throw CatchUpFailedException.forStatusCode(response.statusCode);
  }

  /// Refus communs à toute la synchronisation.
  void _checkAccess(http.Response response, Uri instanceUrl) {
    switch (response.statusCode) {
      case 401:
        throw SessionRefusedException.forInstance(instanceUrl);
      case 426:
        throw OutdatedApplicationException.forInstance(instanceUrl);
    }
  }

  Map<String, String> _createHeaders(Session session) {
    return <String, String>{
      'Accept': 'application/json',
      'Authorization': 'Bearer ${session.token}',
      _protocolVersionHeader: ProtocolVersion.current.toString(),
    };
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
              ..._createHeaders(session),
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

  Future<http.Response> _requestCatchUp({
    required Session session,
    required int lastKnownSequence,
  }) async {
    try {
      return await _httpClient
          .get(
            session.instanceUrl.resolve(
              '/api/operations?since=$lastKnownSequence',
            ),
            headers: _createHeaders(session),
          )
          .timeout(_timeout);
    } on Exception {
      throw CatchUpFailedException.forUnreachableInstance(session.instanceUrl);
    }
  }

  OperationCatchUp _readOperationCatchUp(
    http.Response response,
    Uri instanceUrl,
  ) {
    final Object? responseData = _responseDecoder.decode(response);
    if (responseData case {
      'operations': final List<Object?> operationsJson,
      'hasMore': final bool hasMore,
    }) {
      return OperationCatchUp(
        operations: <RecordedOperation>[
          for (final Object? operationJson in operationsJson)
            _readRecordedOperation(operationJson, instanceUrl),
        ],
        hasMore: hasMore,
      );
    }

    throw CatchUpFailedException.forUnexpectedResponse(instanceUrl);
  }

  RecordedOperation _readRecordedOperation(
    Object? operationJson,
    Uri instanceUrl,
  ) {
    if (operationJson is Map<String, Object?>) {
      final Object? serverSequence = operationJson['serverSequence'];
      if (serverSequence is int) {
        try {
          return RecordedOperation(
            operation: Operation.fromJson(operationJson),
            serverSequence: serverSequence,
          );
        } on Exception {
          // Opération incomplète, genre ou HLC hors format.
          throw CatchUpFailedException.forUnexpectedResponse(instanceUrl);
        }
      }
    }

    throw CatchUpFailedException.forUnexpectedResponse(instanceUrl);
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
