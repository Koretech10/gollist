/// Un texte saisi que le serveur refuserait.
///
/// Pas de constructeur par défaut : l’exception se construit uniquement par
/// ses constructeurs nommés.
class InvalidSyncedTextException implements Exception {
  InvalidSyncedTextException.forBlankText()
    : message = 'Le texte ne peut pas être vide.';

  InvalidSyncedTextException.forLength(int length, int maxLength)
    : message =
          'Le texte compte $length caractères, au-delà des $maxLength permis.';

  InvalidSyncedTextException.forNullCharacter()
    : message = 'Le texte contient un caractère nul.';

  final String message;

  @override
  String toString() {
    return 'InvalidSyncedTextException : $message';
  }
}
