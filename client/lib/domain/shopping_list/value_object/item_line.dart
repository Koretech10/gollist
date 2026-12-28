/// La ligne d’un article à l’écran, sans ses champs de synchronisation.
class ItemLine {
  const ItemLine({
    required this.itemId,
    required this.categoryId,
    required this.label,
    required this.isChecked,
    required this.checkerName,
  });

  final String itemId;

  /// Peut désigner une catégorie supprimée (CLAUDE.md §7).
  final String categoryId;

  final String label;
  final bool isChecked;

  /// Nom de la personne qui a coché l’article. Vide s’il ne l’est pas, ou si
  /// l’appareil ne connaît pas encore ce compte.
  final String? checkerName;
}
