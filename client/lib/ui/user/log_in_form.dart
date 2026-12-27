import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/ui/user/log_in_form_state.dart';

/// Formulaire de connexion : adresse de l’instance, identifiant, mot de passe.
class LogInForm extends ConsumerStatefulWidget {
  const LogInForm({super.key});

  @override
  LogInFormState createState() {
    return LogInFormState();
  }
}
