/// Un champ hors de la liste blanche des champs synchronisés de son entité
/// (docs/normes/commun.md §2).
///
/// Pas de constructeur par défaut : l’exception se construit uniquement par
/// ses constructeurs nommés.
class UnknownSyncFieldException implements Exception {
  UnknownSyncFieldException.forEntityTypeAndField(
    String entityType,
    String field,
  ) : message = 'Le champ « $field » de $entityType n’est pas synchronisé.';

  final String message;

  @override
  String toString() {
    return 'UnknownSyncFieldException : $message';
  }
}
