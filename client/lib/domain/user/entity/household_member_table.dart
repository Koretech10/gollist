import 'package:drift/drift.dart';

/// Les comptes du foyer, désactivés compris : l’appareil affiche hors ligne
/// le nom ou les initiales de l’auteur d’une modification (F05).
///
/// Une copie de ce que donne le serveur, sans champ de synchronisation :
/// l’appareil ne les modifie jamais.
@DataClassName('HouseholdMember')
class HouseholdMemberTable extends Table {
  @override
  String get tableName => 'household_member';

  late final TextColumn id = text()();
  late final TextColumn name = text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
