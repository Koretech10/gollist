/// Une action de l’utilisateur sur une entité que l’appareil ne peut pas
/// écrire : une modification ne crée jamais d’entité, et une entité
/// supprimée ne réapparaît jamais (CLAUDE.md §1).
///
/// Pas de constructeur par défaut : l’exception se construit uniquement par
/// ses constructeurs nommés.
class UnwritableEntityException implements Exception {
  UnwritableEntityException.forUnknownEntity(String entityType, String entityId)
    : message = 'L’entité $entityType $entityId est inconnue de l’appareil.';

  UnwritableEntityException.forDeletedEntity(String entityType, String entityId)
    : message = 'L’entité $entityType $entityId est supprimée.';

  UnwritableEntityException.forExistingEntity(
    String entityType,
    String entityId,
  ) : message = 'L’entité $entityType $entityId existe déjà.';

  final String message;

  @override
  String toString() {
    return 'UnwritableEntityException : $message';
  }
}
