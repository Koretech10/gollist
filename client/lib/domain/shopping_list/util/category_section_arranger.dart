import 'package:gollist/domain/shopping_list/value_object/category_section.dart';
import 'package:gollist/domain/shopping_list/value_object/category_title.dart';
import 'package:gollist/domain/shopping_list/value_object/item_line.dart';

/// Range les articles d’une liste sous leur catégorie, en gardant l’ordre
/// reçu des unes et des autres.
///
/// Un article dont la catégorie est supprimée s’affiche dans « Sans
/// catégorie » (CLAUDE.md §7). Dès que la liste a une autre catégorie,
/// « Sans catégorie » n’apparaît que si elle contient un article.
class CategorySectionArranger {
  const CategorySectionArranger();

  static const String defaultCategoryName = 'Sans catégorie';

  /// [categoryTitles] ne contient que les catégories non supprimées.
  List<CategorySection> arrange({
    required List<CategoryTitle> categoryTitles,
    required List<ItemLine> itemLines,
  }) {
    final List<ItemLine> uncategorizedLines = _findUncategorizedLines(
      categoryTitles,
      itemLines,
    );
    final List<CategorySection> sections = <CategorySection>[];
    bool hasDefaultCategory = false;
    for (final CategoryTitle categoryTitle in categoryTitles) {
      if (!categoryTitle.isDefault) {
        sections.add(
          CategorySection(
            categoryName: categoryTitle.name,
            itemLines: <ItemLine>[
              for (final ItemLine itemLine in itemLines)
                if (itemLine.categoryId == categoryTitle.id) itemLine,
            ],
          ),
        );
      } else if (!hasDefaultCategory) {
        hasDefaultCategory = true;
        if (uncategorizedLines.isNotEmpty || categoryTitles.length == 1) {
          sections.add(
            CategorySection(
              categoryName: categoryTitle.name,
              itemLines: uncategorizedLines,
            ),
          );
        }
      }
    }

    // Aucun article ne disparaît de l’écran, même si « Sans catégorie »
    // n’est pas encore arrivée sur l’appareil.
    if (!hasDefaultCategory && uncategorizedLines.isNotEmpty) {
      sections.add(
        CategorySection(
          categoryName: defaultCategoryName,
          itemLines: uncategorizedLines,
        ),
      );
    }

    return sections;
  }

  /// Les articles de « Sans catégorie », et ceux d’une catégorie que la liste
  /// n’a plus.
  List<ItemLine> _findUncategorizedLines(
    List<CategoryTitle> categoryTitles,
    List<ItemLine> itemLines,
  ) {
    final Set<String> namedCategoryIds = <String>{
      for (final CategoryTitle categoryTitle in categoryTitles)
        if (!categoryTitle.isDefault) categoryTitle.id,
    };

    return <ItemLine>[
      for (final ItemLine itemLine in itemLines)
        if (!namedCategoryIds.contains(itemLine.categoryId)) itemLine,
    ];
  }
}
