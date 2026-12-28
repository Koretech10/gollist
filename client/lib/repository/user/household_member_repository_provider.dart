import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/database/gollist_database_provider.dart';
import 'package:gollist/domain/user/repository/household_member_repository.dart';
import 'package:gollist/repository/user/drift_household_member_repository.dart';

final Provider<HouseholdMemberRepository> householdMemberRepositoryProvider =
    Provider<HouseholdMemberRepository>((Ref ref) {
      return DriftHouseholdMemberRepository(ref.watch(gollistDatabaseProvider));
    });
