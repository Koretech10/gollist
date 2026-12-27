import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/user/command/log_in_command.dart';
import 'package:gollist/domain/user/exception/invalid_instance_address_exception.dart';
import 'package:gollist/domain/user/exception/log_in_failed_exception.dart';
import 'package:gollist/domain/user/exception/unsent_operations_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/ui/user/log_in_command_handler_provider.dart';
import 'package:gollist/ui/user/log_in_form.dart';
import 'package:gollist/ui/user/session_provider.dart';
import 'package:gollist/ui/user/unsent_operations_dialog.dart';
import 'package:material_ui/material_ui.dart';

class LogInFormState extends ConsumerState<LogInForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _instanceAddressController =
      TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoggingIn = false;
  String? _errorMessage;

  /// Pour une reconnexion, l’adresse est déjà connue.
  @override
  void initState() {
    super.initState();
    final Session? previousSession = ref.read(sessionProvider).value;
    if (previousSession != null) {
      _instanceAddressController.text = previousSession.instanceUrl.toString();
    }
  }

  @override
  void dispose() {
    _instanceAddressController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String? errorMessage = _errorMessage;

    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: <Widget>[
            TextFormField(
              controller: _instanceAddressController,
              decoration: const InputDecoration(
                labelText: 'Adresse de l’instance',
                hintText: 'gollist.exemple.fr',
              ),
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              validator: _validateRequired,
            ),
            TextFormField(
              controller: _usernameController,
              decoration: const InputDecoration(labelText: 'Identifiant'),
              textInputAction: TextInputAction.next,
              autocorrect: false,
              autofillHints: const <String>[AutofillHints.username],
              validator: _validateRequired,
            ),
            TextFormField(
              controller: _passwordController,
              decoration: const InputDecoration(labelText: 'Mot de passe'),
              obscureText: true,
              textInputAction: TextInputAction.done,
              autofillHints: const <String>[AutofillHints.password],
              validator: _validateRequired,
              onFieldSubmitted: (String _) => _logIn(),
            ),
            if (errorMessage != null)
              Text(
                errorMessage,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _isLoggingIn ? null : _logIn,
              child: Text(_isLoggingIn ? 'Connexion…' : 'Se connecter'),
            ),
          ],
        ),
      ),
    );
  }

  String? _validateRequired(String? fieldText) {
    if (fieldText == null || fieldText.trim().isEmpty) {
      return 'Ce champ est obligatoire.';
    }

    return null;
  }

  Future<void> _logIn({bool discardsUnsentOperations = false}) async {
    // La touche « Terminé » du clavier passe ici même pendant une connexion.
    if (_isLoggingIn || _formKey.currentState?.validate() != true) {
      return;
    }

    setState(() {
      _isLoggingIn = true;
      _errorMessage = null;
    });

    String? errorMessage;
    int unsentActionCount = 0;
    try {
      await ref
          .read(logInCommandHandlerProvider)
          .call(
            LogInCommand(
              instanceAddress: _instanceAddressController.text,
              username: _usernameController.text,
              password: _passwordController.text,
              discardsUnsentOperations: discardsUnsentOperations,
            ),
          );
    } on InvalidInstanceAddressException catch (exception) {
      errorMessage = exception.message;
    } on UnsentOperationsException catch (exception) {
      unsentActionCount = exception.actionCount;
    } on LogInFailedException catch (exception) {
      errorMessage = exception.message;
    } on PlatformException {
      errorMessage = 'L’appareil n’a pas pu enregistrer la session.';
    }

    if (!mounted) {
      return;
    }
    if (unsentActionCount > 0) {
      setState(() {
        _isLoggingIn = false;
      });
      await _confirmInstanceChange(unsentActionCount);
      return;
    }
    if (errorMessage == null) {
      // GollistApp remplace alors cet écran par l’accueil.
      ref.invalidate(sessionProvider);
      // Ouvert par-dessus l’accueil, l’écran se ferme lui-même.
      final NavigatorState navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop(true);
        return;
      }
    }
    setState(() {
      _isLoggingIn = false;
      _errorMessage = errorMessage;
    });
  }

  Future<void> _confirmInstanceChange(int unsentActionCount) async {
    final bool? isConfirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext _) =>
          UnsentOperationsDialog(actionCount: unsentActionCount),
    );
    if (isConfirmed == true && mounted) {
      await _logIn(discardsUnsentOperations: true);
    }
  }
}
