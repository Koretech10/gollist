/// Garde le numéro de séquence de la dernière opération du serveur appliquée
/// à la base locale : le rattrapage reprend après lui.
///
/// Il s’enregistre dans la transaction qui applique les opérations : une
/// réception interrompue ne saute ni ne perd aucune d’elles.
abstract interface class LastServerSequenceRepository {
  /// 0 tant que l’appareil n’a reçu aucune opération.
  Future<int> findLastServerSequence();

  Future<void> saveLastServerSequence(int lastServerSequence);
}
