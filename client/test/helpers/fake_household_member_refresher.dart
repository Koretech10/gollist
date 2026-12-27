import 'package:gollist/domain/user/service/household_member_refresher.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Compte les relectures des membres du foyer, et échoue à la demande.
class FakeHouseholdMemberRefresher implements HouseholdMemberRefresher {
  int refreshCount = 0;
  int unknownCheckerSearchCount = 0;

  /// Levée à chaque relecture, tant qu’elle est renseignée.
  Exception? failure;

  @override
  Future<void> refresh(Session session) async {
    refreshCount++;
    final Exception? currentFailure = failure;
    if (currentFailure != null) {
      throw currentFailure;
    }
  }

  @override
  Future<void> refreshIfCheckerIsUnknown(Session session) async {
    unknownCheckerSearchCount++;
  }
}
