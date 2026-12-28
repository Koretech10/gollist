import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/api/user/http_household_member_source.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/user/exception/household_members_unavailable_exception.dart';
import 'package:gollist/domain/user/service/household_member_refresher.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/repository/user/drift_household_member_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../helpers/local_writer_fixture.dart';
import '../../../helpers/operation_factory.dart';

/// Avec la vraie base et le vrai client HTTP, devant un serveur factice.
void main() {
  const String marieId = '01JFZ9A0000000000000000001';
  const String paulId = '01JFZ9A0000000000000000002';
  const String itemId = '01JFZ9B0000000000000000001';
  final Session session = Session(
    instanceUrl: Uri.parse('https://gollist.exemple.fr'),
    token: 'jeton',
    userId: marieId,
    userName: 'Marie',
  );

  late LocalWriterFixture fixture;
  late HouseholdMemberRefresher refresher;
  late http.Response serverResponse;
  late int requestCount;

  setUp(() {
    fixture = LocalWriterFixture();
    requestCount = 0;
    serverResponse = http.Response(
      '{"users":[{"id":"$marieId","name":"Marie"}]}',
      200,
    );
    refresher = HouseholdMemberRefresher(
      householdMemberRepository: DriftHouseholdMemberRepository(
        fixture.database,
      ),
      householdMemberSource: HttpHouseholdMemberSource(
        MockClient((http.Request _) async {
          requestCount++;
          return serverResponse;
        }),
      ),
    );
  });

  tearDown(() async {
    await fixture.close();
  });

  Future<List<String>> findMemberNames() async {
    return <String>[
      for (final HouseholdMember householdMember
          in await fixture.database
              .select(fixture.database.householdMemberTable)
              .get())
        householdMember.name,
    ];
  }

  Future<void> checkItemAs(String userId) async {
    await fixture.localWriter.updateField(
      entityType: 'Item',
      entityId: itemId,
      field: 'isChecked',
      fieldValue: true,
      authorId: userId,
    );
  }

  Future<void> createItem() async {
    await fixture.localWriter.create(
      entityType: 'Item',
      entityId: itemId,
      createdValue: <String, Object?>{
        'shoppingList': OperationFactory.shoppingListId,
        'category': OperationFactory.categoryId,
        'label': 'lait',
        'isChecked': false,
        'position': 'V',
      },
      authorId: marieId,
    );
  }

  test('remplace les membres connus, et les garde après un échec', () async {
    await refresher.refresh(session);
    serverResponse = http.Response(
      '{"users":[{"id":"$marieId","name":"Marion"},'
      '{"id":"$paulId","name":"Paul"}]}',
      200,
    );
    await refresher.refresh(session);
    expect(await findMemberNames(), <String>['Marion', 'Paul']);

    serverResponse = http.Response('<html>', 502);
    await expectLater(
      refresher.refresh(session),
      throwsA(isA<HouseholdMembersUnavailableException>()),
    );
    expect(await findMemberNames(), <String>['Marion', 'Paul']);
  });

  test('ne redemande les membres que pour un auteur inconnu', () async {
    await refresher.refresh(session);
    await createItem();
    await refresher.refreshIfCheckerIsUnknown(session);
    await checkItemAs(marieId);
    await refresher.refreshIfCheckerIsUnknown(session);
    expect(requestCount, 1);

    await fixture.localWriter.updateField(
      entityType: 'Item',
      entityId: itemId,
      field: 'isChecked',
      fieldValue: false,
      authorId: paulId,
    );
    await checkItemAs(paulId);
    await refresher.refreshIfCheckerIsUnknown(session);
    expect(requestCount, 2);
  });
}
