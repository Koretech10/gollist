import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/shopping_list/util/category_section_arranger.dart';
import 'package:gollist/domain/shopping_list/value_object/category_section.dart';
import 'package:gollist/domain/shopping_list/value_object/category_title.dart';
import 'package:gollist/domain/shopping_list/value_object/item_line.dart';

void main() {
  const CategoryTitle defaultCategory = CategoryTitle(
    id: 'sans',
    name: 'Sans catégorie',
    isDefault: true,
  );
  const CategoryTitle freshProducts = CategoryTitle(
    id: 'frais',
    name: 'Frais',
    isDefault: false,
  );

  ItemLine createLine(String label, String categoryId) {
    return ItemLine(
      itemId: label,
      categoryId: categoryId,
      label: label,
      isChecked: false,
      checkerName: null,
    );
  }

  /// Une ligne de texte par section : « Frais : lait, beurre ».
  List<String> arrange(
    List<CategoryTitle> categoryTitles,
    List<ItemLine> itemLines,
  ) {
    final List<CategorySection> sections = const CategorySectionArranger()
        .arrange(categoryTitles: categoryTitles, itemLines: itemLines);

    return <String>[
      for (final CategorySection section in sections)
        '${section.categoryName} : '
            '${<String>[for (final ItemLine line in section.itemLines) line.label].join(', ')}',
    ];
  }

  test('range les articles sous leur catégorie, dans l’ordre reçu', () {
    expect(
      arrange(
        <CategoryTitle>[freshProducts, defaultCategory],
        <ItemLine>[
          createLine('pain', 'sans'),
          createLine('lait', 'frais'),
          createLine('beurre', 'frais'),
        ],
      ),
      <String>['Frais : lait, beurre', 'Sans catégorie : pain'],
    );
  });

  test('n’affiche « Sans catégorie » vide que si elle est seule', () {
    expect(arrange(<CategoryTitle>[defaultCategory], <ItemLine>[]), <String>[
      'Sans catégorie : ',
    ]);
    expect(
      arrange(<CategoryTitle>[defaultCategory, freshProducts], <ItemLine>[]),
      <String>['Frais : '],
    );
  });

  test('range dans « Sans catégorie » l’article d’une catégorie supprimée', () {
    final List<ItemLine> itemLines = <ItemLine>[
      createLine('vis', 'supprimée'),
      createLine('pain', 'sans'),
    ];

    expect(
      arrange(<CategoryTitle>[defaultCategory, freshProducts], itemLines),
      <String>['Sans catégorie : vis, pain', 'Frais : '],
    );
    // « Sans catégorie » pas encore reçue.
    expect(arrange(<CategoryTitle>[freshProducts], itemLines), <String>[
      'Frais : ',
      'Sans catégorie : vis, pain',
    ]);
  });
}
