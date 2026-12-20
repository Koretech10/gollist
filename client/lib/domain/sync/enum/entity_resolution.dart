/// Décision de l’EntityResolver pour une opération reçue.
enum EntityResolution {
  /// L’opération s’applique à l’entité. Pour une modification, le
  /// FieldResolver décide ensuite champ par champ.
  apply('apply'),

  /// L’état détenu de l’entité est conservé : l’opération est refusée.
  keepCurrent('keep_current');

  const EntityResolution(this.value);

  /// Même valeur que EntityResolution côté serveur.
  final String value;
}
