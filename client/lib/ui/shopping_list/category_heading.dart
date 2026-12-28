import 'package:material_ui/material_ui.dart';

/// Titre d’une catégorie, au-dessus de ses articles.
class CategoryHeading extends StatelessWidget {
  const CategoryHeading({required this.categoryName, super.key});

  final String categoryName;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(
          categoryName,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}
