import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/api/user/http_household_member_source.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/user/exception/household_members_unavailable_exception.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final Session session = Session(
    instanceUrl: Uri.parse('https://gollist.exemple.fr'),
    token: 'jeton',
    userId: '01JFZ9A0000000000000000001',
    userName: 'Marie',
  );

  Future<List<HouseholdMember>> fetchAll(MockClientHandler respond) {
    return HttpHouseholdMemberSource(MockClient(respond)).fetchAll(session);
  }

  test('demande les membres du foyer et lit leur nom', () async {
    late http.Request sentRequest;

    final List<HouseholdMember> householdMembers = await fetchAll((
      http.Request request,
    ) async {
      sentRequest = request;
      return http.Response.bytes(
        '{"users":[{"id":"1","name":"Zo\u00c3\u00a9"}]}'.codeUnits,
        200,
      );
    });

    expect(sentRequest.url.toString(), 'https://gollist.exemple.fr/api/users');
    expect(sentRequest.headers['Authorization'], 'Bearer jeton');
    expect(householdMembers, const <HouseholdMember>[
      HouseholdMember(id: '1', name: 'Zoé'),
    ]);
  });

  test('distingue une session refusée', () async {
    await expectLater(
      fetchAll((http.Request _) async => http.Response('{}', 401)),
      throwsA(isA<SessionRefusedException>()),
    );
  });

  test('signale une erreur, une réponse illisible ou une coupure', () async {
    for (final MockClientHandler failingHandler in <MockClientHandler>[
      (http.Request _) async => http.Response('{}', 404),
      (http.Request _) async => http.Response('<html></html>', 200),
      (http.Request _) async => http.Response('{"users":[{"id":"1"}]}', 200),
      (http.Request _) async => throw http.ClientException('coupé'),
    ]) {
      await expectLater(
        fetchAll(failingHandler),
        throwsA(isA<HouseholdMembersUnavailableException>()),
      );
    }
  });
}
