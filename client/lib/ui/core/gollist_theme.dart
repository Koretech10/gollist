import 'package:material_ui/material_ui.dart';

/// Thèmes clair et sombre de l'application, dérivés d'une même couleur.
class GollistTheme {
  /// Couleur de base, reprise par le manifeste de la PWA (web/manifest.json).
  static const Color seedColor = Color(0xFF2E7D32);

  static ThemeData light() {
    return _themeFor(Brightness.light);
  }

  static ThemeData dark() {
    return _themeFor(Brightness.dark);
  }

  static ThemeData _themeFor(Brightness brightness) {
    final ThemeData theme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: seedColor,
        brightness: brightness,
      ),
    );

    return theme.copyWith(snackBarTheme: _snackBarThemeFor(theme));
  }

  /// Par défaut, Material inverse les couleurs d'un SnackBar : clair sur le
  /// thème sombre, sombre sur le thème clair.
  static SnackBarThemeData _snackBarThemeFor(ThemeData theme) {
    final ColorScheme colors = theme.colorScheme;

    return SnackBarThemeData(
      backgroundColor: colors.surfaceContainerHigh,
      // La taille du texte vient de la typographie : theme.textTheme ne porte
      // ici que les couleurs et la police.
      contentTextStyle: theme.typography.englishLike.bodyMedium
          ?.merge(theme.textTheme.bodyMedium)
          .copyWith(color: colors.onSurface),
      actionTextColor: colors.primary,
    );
  }
}
