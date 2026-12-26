/// Un type d’entité qui n’est pas synchronisé (docs/normes/commun.md §2).
///
/// Pas de constructeur par défaut : l’exception se construit uniquement par
/// ses constructeurs nommés.
class UnknownSyncEntityTypeException implements Exception {
  UnknownSyncEntityTypeException.forEntityType(String entityType)
    : message = 'Le type d’entité « $entityType » n’est pas synchronisé.';

  final String message;

  @override
  String toString() {
    return 'UnknownSyncEntityTypeException : $message';
  }
}
