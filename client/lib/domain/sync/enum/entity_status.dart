/// État d’une entité synchronisée face à une opération reçue.
enum EntityStatus {
  /// L’entité n’a jamais été créée, ou sa pierre tombale a été purgée.
  absent('absent'),

  alive('alive'),

  /// L’entité porte une pierre tombale (deletedAt).
  deleted('deleted');

  const EntityStatus(this.value);

  /// Même valeur que EntityStatus côté serveur.
  final String value;
}
