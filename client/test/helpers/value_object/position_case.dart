/// Cas de test du PositionGenerator : deux positions voisines, éventuellement
/// absentes, et la position attendue entre elles.
class PositionCase {
  PositionCase({
    required this.description,
    required this.previousPosition,
    required this.nextPosition,
    required this.expectedPosition,
  });

  final String description;

  /// Position de l’élément précédent, nulle pour un ajout en tête.
  final String? previousPosition;

  /// Position de l’élément suivant, nulle pour un ajout en fin.
  final String? nextPosition;

  final String expectedPosition;
}
