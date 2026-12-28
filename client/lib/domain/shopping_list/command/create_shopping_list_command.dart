/// Crée une liste avec sa catégorie « Sans catégorie » (F01).
class CreateShoppingListCommand {
  const CreateShoppingListCommand({
    required this.shoppingListId,
    required this.name,
    required this.position,
    required this.authorId,
  });

  final String shoppingListId;
  final String name;

  /// Générée par PositionGenerator parmi les autres listes.
  final String position;

  final String authorId;
}
