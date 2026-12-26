/// Ajoute un article non coché à une catégorie d’une liste (F04).
///
/// L’appelant génère l’identifiant : l’éditeur doit connaître la ligne avant
/// qu’elle ne soit enregistrée.
class CreateItemCommand {
  const CreateItemCommand({
    required this.itemId,
    required this.shoppingListId,
    required this.categoryId,
    required this.label,
    required this.position,
    required this.authorId,
  });

  final String itemId;
  final String shoppingListId;
  final String categoryId;
  final String label;

  /// Générée par PositionGenerator entre les deux articles voisins.
  final String position;

  final String authorId;
}
