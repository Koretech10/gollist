import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/sync/enum/sync_status.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/ui/core/gollist_theme.dart';
import 'package:gollist/ui/shopping_list/shopping_list_screen.dart';
import 'package:gollist/ui/sync/sync_status_provider.dart';
import 'package:gollist/ui/user/log_in_screen.dart';
import 'package:gollist/ui/user/session_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Racine de l'application : thèmes clair et sombre, premier écran selon
/// qu'une session est ouverte ou non.
class GollistApp extends ConsumerWidget {
  const GollistApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Garde la synchronisation active quel que soit l’écran affiché, sans
    // reconstruire l’application à chaque changement d’état.
    ref.listen(syncStatusProvider, (SyncStatus? _, SyncStatus _) {});

    return MaterialApp(
      title: 'Gollist',
      debugShowCheckedModeBanner: false,
      theme: GollistTheme.light(),
      darkTheme: GollistTheme.dark(),
      // Le thème suit le réglage clair ou sombre de l'appareil.
      themeMode: ThemeMode.system,
      home: _buildFirstScreen(ref.watch(sessionProvider)),
    );
  }

  Widget _buildFirstScreen(AsyncValue<Session?> session) {
    // Une session illisible (clé du système perdue) se remplace en se
    // reconnectant.
    if (session.hasError) {
      return const LogInScreen();
    }
    // Lecture locale, le temps d'une image : pas d'indicateur de chargement.
    if (!session.hasValue) {
      return const Scaffold();
    }
    if (session.value == null) {
      return const LogInScreen();
    }

    return const ShoppingListScreen();
  }
}
