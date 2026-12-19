import 'package:gollist/ui/core/gollist_theme.dart';
import 'package:gollist/ui/core/home_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Racine de l'application : thèmes clair et sombre, écran d'accueil.
class GollistApp extends StatelessWidget {
  const GollistApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gollist',
      debugShowCheckedModeBanner: false,
      theme: GollistTheme.light(),
      darkTheme: GollistTheme.dark(),
      // Le thème suit le réglage clair ou sombre de l'appareil.
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
    );
  }
}
