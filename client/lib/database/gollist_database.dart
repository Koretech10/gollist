import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'gollist_database.g.dart';

/// Base locale de l'appareil (SQLite, via drift).
///
/// Elle n'a encore aucune table : les tables synchronisées arrivent avec le
/// lot 3 du plan de développement.
@DriftDatabase(tables: <Type>[])
class GollistDatabase extends _$GollistDatabase {
  /// Ouvre la base d'une connexion donnée : en mémoire dans les tests.
  GollistDatabase(super.connection);

  /// Ouvre le fichier de la base sur l'appareil. La connexion n'est établie
  /// qu'à la première requête.
  GollistDatabase.onDevice() : super(driftDatabase(name: 'gollist'));

  // Toute modification du schéma incrémente ce numéro et ajoute une étape de
  // migration testée (docs/normes/client.md §5). drift_dev ne lit ce numéro
  // que s'il est écrit avec « => ».
  @override
  int get schemaVersion => 1;
}
