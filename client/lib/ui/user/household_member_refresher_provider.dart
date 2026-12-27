import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/api/user/household_member_source_provider.dart';
import 'package:gollist/domain/user/service/household_member_refresher.dart';
import 'package:gollist/repository/user/household_member_repository_provider.dart';

final Provider<HouseholdMemberRefresher> householdMemberRefresherProvider =
    Provider<HouseholdMemberRefresher>((Ref ref) {
      return HouseholdMemberRefresher(
        householdMemberRepository: ref.watch(householdMemberRepositoryProvider),
        householdMemberSource: ref.watch(householdMemberSourceProvider),
      );
    });
