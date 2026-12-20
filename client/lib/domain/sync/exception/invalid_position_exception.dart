/// Une position hors du format de l’indexation fractionnaire, ou deux
/// positions voisines dans le mauvais ordre ou égales (CLAUDE.md §7).
///
/// Pas de constructeur par défaut : l’exception se construit uniquement par
/// ses constructeurs nommés.
class InvalidPositionException implements Exception {
  InvalidPositionException.forPosition(String position)
    : message =
          'Position invalide : « $position ». Elle doit compter au moins un '
          'caractère ASCII alphanumérique et ne pas finir par 0.';

  InvalidPositionException.forOrder(
    String previousPosition,
    String nextPosition,
  ) : message =
          'La position précédente « $previousPosition » doit précéder la '
          'position suivante « $nextPosition ».';

  InvalidPositionException.forEqualPositions(String position)
    : message =
          'Aucune position ne s’insère entre deux éléments à la même position '
          '« $position » : il faut d’abord les redistribuer.';

  final String message;

  @override
  String toString() {
    return 'InvalidPositionException : $message';
  }
}
