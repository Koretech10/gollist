import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/shopping_list/command/check_item_command.dart';
import 'package:gollist/domain/shopping_list/value_object/item_line.dart';
import 'package:gollist/domain/sync/exception/unwritable_entity_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/ui/shopping_list/check_item_command_handler_provider.dart';
import 'package:gollist/ui/shopping_list/checker_badge.dart';
import 'package:gollist/ui/user/session_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Une ligne d’article : sa case, son libellé, et les initiales de la
/// personne qui l’a coché (F05). Un article coché reste à sa place.
class ItemLineTile extends ConsumerWidget {
  const ItemLineTile({required this.itemLine, super.key});

  /// Zone tactile minimale (docs/normes/client.md §7).
  static const double _touchTargetSize = 48;

  final ItemLine itemLine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? checkerName = itemLine.checkerName;

    // Une ligne entière se lit d’un trait avec un lecteur d’écran.
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(left: 4, right: 16),
        child: Row(
          children: <Widget>[
            SizedBox.square(
              dimension: _touchTargetSize,
              child: Checkbox(
                value: itemLine.isChecked,
                onChanged: (bool? isChecked) async {
                  await _checkItem(ref, isChecked: isChecked ?? false);
                },
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(itemLine.label, style: _getLabelStyle(context)),
              ),
            ),
            if (checkerName != null) ...<Widget>[
              const SizedBox(width: 12),
              CheckerBadge(checkerName: checkerName),
            ],
          ],
        ),
      ),
    );
  }

  /// Barré et atténué une fois coché, mais avec une couleur de texte du
  /// thème, assez contrastée pour être relue.
  TextStyle? _getLabelStyle(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? labelStyle = theme.textTheme.bodyLarge;
    if (!itemLine.isChecked) {
      return labelStyle;
    }

    return labelStyle?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      decoration: TextDecoration.lineThrough,
      decorationColor: theme.colorScheme.onSurfaceVariant,
    );
  }

  Future<void> _checkItem(WidgetRef ref, {required bool isChecked}) async {
    final Session? session = ref.read(sessionProvider).value;
    if (session == null) {
      return;
    }

    try {
      await ref
          .read(checkItemCommandHandlerProvider)
          .call(
            CheckItemCommand(
              itemId: itemLine.itemId,
              isChecked: isChecked,
              authorId: session.userId,
            ),
          );
    } on UnwritableEntityException {
      // Supprimé par un autre appareil au moment du geste : la ligne
      // disparaît d’elle-même.
    }
  }
}
