/// Rattache la base locale à une seule instance : les données de deux
/// instances ne se mélangent jamais (CLAUDE.md §7).
abstract interface class LocalInstanceRepository {
  /// Renvoie `null` avant la première connexion.
  Future<Uri?> findInstanceUrl();

  /// Efface toutes les données locales, file d’opérations et identifiant de
  /// l’appareil compris, puis rattache la base vide à [instanceUrl].
  ///
  /// À n’appeler que synchronisation arrêtée : une réponse de l’ancienne
  /// instance s’écrirait dans la base de la nouvelle.
  Future<void> eraseForInstance(Uri instanceUrl);
}
