import 'package:gollist/domain/sync/exception/invalid_synced_text_exception.dart';

/// Vérifie un texte saisi (nom, libellé) avant qu’il n’entre dans la file,
/// avec les règles de SyncedText côté serveur. Le serveur refuse tout le lot
/// d’une opération mal formée : une seule bloquerait l’envoi de la file.
class SyncedTextValidator {
  const SyncedTextValidator();

  static const int maxLength = 255;

  /// Lève [InvalidSyncedTextException] pour un texte que le serveur
  /// refuserait.
  void validate(String text) {
    if (text.trim().isEmpty) {
      throw InvalidSyncedTextException.forBlankText();
    }
    // Des caractères Unicode, comme le serveur : String.length compterait
    // deux unités pour un émoji.
    final int length = text.runes.length;
    if (length > maxLength) {
      throw InvalidSyncedTextException.forLength(length, maxLength);
    }
    if (text.contains('\u0000')) {
      throw InvalidSyncedTextException.forNullCharacter();
    }
  }
}
