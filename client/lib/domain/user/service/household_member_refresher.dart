import 'package:gollist/domain/user/repository/household_member_repository.dart';
import 'package:gollist/domain/user/service/household_member_source.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Tient à jour les membres du foyer connus de l’appareil : une opération ne
/// porte que l’id de son auteur.
class HouseholdMemberRefresher {
  HouseholdMemberRefresher({
    required this._householdMemberRepository,
    required this._householdMemberSource,
  });

  final HouseholdMemberRepository _householdMemberRepository;
  final HouseholdMemberSource _householdMemberSource;

  /// Lève les exceptions de [HouseholdMemberSource.fetchAll]. Les membres
  /// connus sont alors gardés.
  Future<void> refresh(Session session) async {
    await _householdMemberRepository.replaceAll(
      await _householdMemberSource.fetchAll(session),
    );
  }

  /// Ne demande rien au serveur tant que tous les auteurs sont connus.
  Future<void> refreshIfCheckerIsUnknown(Session session) async {
    if (await _householdMemberRepository.hasUnknownChecker()) {
      await refresh(session);
    }
  }
}
