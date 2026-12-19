/// Cas de test de JsonScenario : un objet JSON à la place d’une liste,
/// ou l’inverse.
class SwappedJsonCase {
  SwappedJsonCase({
    required this.description,
    required this.scenarioJson,
    required this.key,
    required this.expectedJsonType,
  });

  final String description;
  final String scenarioJson;

  /// Clé lue dans le scénario.
  final String key;

  /// `object` ou `list` : le type JSON attendu pour [key].
  final String expectedJsonType;
}
