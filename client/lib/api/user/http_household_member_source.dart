import 'package:gollist/api/json_response_decoder.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/user/exception/household_members_unavailable_exception.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/service/household_member_source.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:http/http.dart' as http;

/// Lit les membres du foyer par `GET /api/users`.
class HttpHouseholdMemberSource implements HouseholdMemberSource {
  HttpHouseholdMemberSource(this._httpClient);

  static const JsonResponseDecoder _responseDecoder = JsonResponseDecoder();
  static const Duration _timeout = Duration(seconds: 15);

  final http.Client _httpClient;

  @override
  Future<List<HouseholdMember>> fetchAll(Session session) async {
    final http.Response response = await _requestMembers(session);
    if (response.statusCode == 401) {
      throw SessionRefusedException.forInstance(session.instanceUrl);
    }
    if (response.statusCode != 200) {
      throw HouseholdMembersUnavailableException.forStatusCode(
        response.statusCode,
      );
    }

    return _readMembers(response, session.instanceUrl);
  }

  Future<http.Response> _requestMembers(Session session) async {
    try {
      return await _httpClient
          .get(
            session.instanceUrl.resolve('/api/users'),
            headers: <String, String>{
              'Accept': 'application/json',
              'Authorization': 'Bearer ${session.token}',
            },
          )
          .timeout(_timeout);
    } on Exception {
      // Réseau coupé ou délai dépassé : les types d’exception diffèrent
      // entre Android et le navigateur.
      throw HouseholdMembersUnavailableException.forUnreachableInstance(
        session.instanceUrl,
      );
    }
  }

  List<HouseholdMember> _readMembers(http.Response response, Uri instanceUrl) {
    final Object? responseData = _responseDecoder.decode(response);
    if (responseData case {'users': final List<Object?> membersJson}) {
      final List<HouseholdMember> householdMembers = <HouseholdMember>[];
      for (final Object? memberJson in membersJson) {
        if (memberJson case {
          'id': final String id,
          'name': final String name,
        }) {
          householdMembers.add(HouseholdMember(id: id, name: name));
        } else {
          throw HouseholdMembersUnavailableException.forUnexpectedResponse(
            instanceUrl,
          );
        }
      }

      return householdMembers;
    }

    throw HouseholdMembersUnavailableException.forUnexpectedResponse(
      instanceUrl,
    );
  }
}
