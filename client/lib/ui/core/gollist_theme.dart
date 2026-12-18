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
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: seedColor,
        brightness: brightness,
      ),
    );
  }
}
