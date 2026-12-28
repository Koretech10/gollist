import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/api/http_client_provider.dart';
import 'package:gollist/api/user/http_household_member_source.dart';
import 'package:gollist/domain/user/service/household_member_source.dart';

final Provider<HouseholdMemberSource> householdMemberSourceProvider =
    Provider<HouseholdMemberSource>((Ref ref) {
      return HttpHouseholdMemberSource(ref.watch(httpClientProvider));
    });
