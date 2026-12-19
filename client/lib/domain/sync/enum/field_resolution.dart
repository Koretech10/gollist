/// Décision du FieldResolver pour une modification reçue d’un champ.
enum FieldResolution {
  /// La modification reçue est la plus récente : elle remplace la valeur.
  apply('apply'),

  /// La valeur détenue est plus récente : la modification reçue est ignorée.
  keepCurrent('keep_current');

  const FieldResolution(this.value);

  /// Même valeur que FieldResolution côté serveur.
  final String value;
}
