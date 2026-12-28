import 'package:gollist/database/gollist_database.dart';

/// Les membres du foyer connus de l’appareil.
abstract interface class HouseholdMemberRepository {
  /// Remplace tous les membres connus par ceux que donne le serveur.
  Future<void> replaceAll(List<HouseholdMember> householdMembers);

  /// Vrai si un article est coché par un compte que l’appareil ne connaît
  /// pas : il a été créé depuis la dernière lecture des membres.
  Future<bool> hasUnknownChecker();
}
