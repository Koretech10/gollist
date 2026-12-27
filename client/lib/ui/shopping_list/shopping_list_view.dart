import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/shopping_list/util/category_section_arranger.dart';
import 'package:gollist/domain/shopping_list/value_object/category_section.dart';
import 'package:gollist/domain/shopping_list/value_object/category_title.dart';
import 'package:gollist/domain/shopping_list/value_object/item_line.dart';
import 'package:gollist/ui/shopping_list/category_heading.dart';
import 'package:gollist/ui/shopping_list/category_titles_provider.dart';
import 'package:gollist/ui/shopping_list/item_line_tile.dart';
import 'package:gollist/ui/shopping_list/item_lines_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Le contenu d’une liste, comme un document : des titres de catégorie et une
/// ligne par article.
class ShoppingListView extends ConsumerWidget {
  const ShoppingListView({required this.shoppingListId, super.key});

  /// Au-delà, les initiales seraient trop loin du libellé sur un écran large.
  static const double _maxContentWidth = 720;

  final String shoppingListId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<CategoryTitle>? categoryTitles = ref
        .watch(categoryTitlesProvider(shoppingListId))
        .value;
    final List<ItemLine>? itemLines = ref
        .watch(itemLinesProvider(shoppingListId))
        .value;
    // Lecture locale, le temps d’une image : pas d’indicateur de chargement.
    if (categoryTitles == null || itemLines == null) {
      return const SizedBox.expand();
    }

    final List<Widget> lines = _buildLines(
      const CategorySectionArranger().arrange(
        categoryTitles: categoryTitles,
        itemLines: itemLines,
      ),
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // Des marges plutôt qu’une liste plus étroite : la molette et la
        // barre de défilement agissent sur toute la largeur de la fenêtre.
        double sideMargin = (constraints.maxWidth - _maxContentWidth) / 2;
        if (sideMargin < 0) {
          sideMargin = 0;
        }

        return ListView.builder(
          padding: EdgeInsets.fromLTRB(
            sideMargin,
            8,
            sideMargin,
            16 + MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: lines.length,
          itemBuilder: (BuildContext _, int index) {
            return lines[index];
          },
        );
      },
    );
  }

  List<Widget> _buildLines(List<CategorySection> sections) {
    return <Widget>[
      for (final CategorySection section in sections) ...<Widget>[
        CategoryHeading(categoryName: section.categoryName),
        for (final ItemLine itemLine in section.itemLines)
          ItemLineTile(
            key: ValueKey<String>(itemLine.itemId),
            itemLine: itemLine,
          ),
      ],
    ];
  }
}
