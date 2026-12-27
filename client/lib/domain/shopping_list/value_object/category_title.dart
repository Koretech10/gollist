/// Ce que l’écran affiche d’une catégorie, sans ses champs de
/// synchronisation.
class CategoryTitle {
  const CategoryTitle({
    required this.id,
    required this.name,
    required this.isDefault,
  });

  final String id;
  final String name;

  /// Vrai pour « Sans catégorie ».
  final bool isDefault;
}
