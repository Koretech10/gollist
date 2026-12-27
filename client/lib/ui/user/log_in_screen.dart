import 'package:gollist/ui/user/log_in_form.dart';
import 'package:material_ui/material_ui.dart';

/// Écran de connexion, affiché tant qu’aucune session n’est ouverte, et
/// par-dessus l’accueil pour remplacer une session refusée.
class LogInScreen extends StatelessWidget {
  const LogInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Connexion')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: const LogInForm(),
            ),
          ),
        ),
      ),
    );
  }
}
