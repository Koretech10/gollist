import 'package:gollist/domain/shopping_list/value_object/item_line.dart';

/// Un titre de catégorie et les articles affichés dessous, dans l’ordre.
class CategorySection {
  const CategorySection({required this.categoryName, required this.itemLines});

  final String categoryName;
  final List<ItemLine> itemLines;
}
