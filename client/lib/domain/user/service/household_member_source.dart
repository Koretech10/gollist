import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Demande à l’instance les membres du foyer.
abstract interface class HouseholdMemberSource {
  /// Lève SessionRefusedException si le jeton n’est plus accepté,
  /// HouseholdMembersUnavailableException pour tout autre échec.
  Future<List<HouseholdMember>> fetchAll(Session session);
}
