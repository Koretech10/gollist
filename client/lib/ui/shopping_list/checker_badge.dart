import 'package:gollist/domain/shopping_list/util/initials_extractor.dart';
import 'package:material_ui/material_ui.dart';

/// Les initiales de la personne qui a coché un article. Son nom entier
/// s’affiche au survol ou par un appui long.
class CheckerBadge extends StatelessWidget {
  const CheckerBadge({required this.checkerName, super.key});

  static const double _radius = 14;

  final String checkerName;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Tooltip(
      message: 'Coché par $checkerName',
      child: CircleAvatar(
        radius: _radius,
        backgroundColor: theme.colorScheme.secondaryContainer,
        // Le nom entier de la bulle suffit à un lecteur d’écran.
        child: ExcludeSemantics(
          child: Text(
            const InitialsExtractor().extract(checkerName),
            // Dans un cercle de taille fixe, le texte ne suit pas la taille
            // de police de l’appareil.
            textScaler: TextScaler.noScaling,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSecondaryContainer,
            ),
          ),
        ),
      ),
    );
  }
}
