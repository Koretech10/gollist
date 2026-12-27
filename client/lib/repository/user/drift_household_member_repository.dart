import 'package:drift/drift.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/user/repository/household_member_repository.dart';

class DriftHouseholdMemberRepository implements HouseholdMemberRepository {
  DriftHouseholdMemberRepository(this._database);

  final GollistDatabase _database;

  @override
  Future<void> replaceAll(List<HouseholdMember> householdMembers) async {
    await _database.transaction(() async {
      await _database.delete(_database.householdMemberTable).go();
      for (final HouseholdMember householdMember in householdMembers) {
        await _database
            .into(_database.householdMemberTable)
            .insert(householdMember);
      }
    });
  }

  @override
  Future<bool> hasUnknownChecker() async {
    final $ItemTableTable item = _database.itemTable;
    final $HouseholdMemberTableTable checker = _database.householdMemberTable;
    final List<TypedResult> itemsWithUnknownChecker =
        await (_database.select(item).join(<Join<HasResultSet, Object?>>[
                leftOuterJoin(checker, checker.id.equalsExp(item.checkedById)),
              ])
              ..where(item.checkedById.isNotNull() & checker.id.isNull())
              ..limit(1))
            .get();

    return itemsWithUnknownChecker.isNotEmpty;
  }
}
