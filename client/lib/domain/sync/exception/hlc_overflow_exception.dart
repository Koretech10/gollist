/// Le HLC suivant ne tient plus dans le format du protocole (CLAUDE.md §7).
///
/// Pas de constructeur par défaut : l’exception se construit uniquement par
/// ses constructeurs nommés, comme HlcOverflowException côté serveur.
class HlcOverflowException implements Exception {
  HlcOverflowException.forMilliseconds(int milliseconds)
    : message =
          'Aucun HLC ne peut porter l’horodatage $milliseconds : il ne tient '
          'plus sur 13 chiffres.';

  final String message;

  @override
  String toString() {
    return 'HlcOverflowException : $message';
  }
}
