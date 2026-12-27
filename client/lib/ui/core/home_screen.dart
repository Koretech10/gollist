import 'package:gollist/ui/sync/session_refused_banner.dart';
import 'package:material_ui/material_ui.dart';

/// Écran d'accueil provisoire, remplacé par les listes de courses.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return ScaffoldMessenger(
      child: Scaffold(
        appBar: AppBar(title: const Text('Gollist')),
        body: SessionRefusedBanner(
          child: Center(
            child: Text(
              'Vos listes de courses',
              style: textTheme.headlineSmall,
            ),
          ),
        ),
      ),
    );
  }
}
