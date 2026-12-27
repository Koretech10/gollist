import 'package:material_ui/material_ui.dart';

/// Demande l’accord de l’utilisateur avant de perdre des modifications
/// jamais envoyées. Renvoie `true` s’il accepte.
class UnsentOperationsDialog extends StatelessWidget {
  const UnsentOperationsDialog({required this.actionCount, super.key});

  /// Largeur maximale d’une boîte de dialogue de Material 3.
  static const double _maxWidth = 560;

  final int actionCount;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      constraints: const BoxConstraints(minWidth: 280, maxWidth: _maxWidth),
      title: const Text('Changer d’instance ?'),
      content: Text(
        '${_describeLoss()} Toutes les listes de cet appareil seront effacées, '
        'puis remplacées par celles de la nouvelle instance.',
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Effacer et se connecter'),
        ),
      ],
    );
  }

  String _describeLoss() {
    if (actionCount == 1) {
      return '1 modification n’a pas encore été envoyée à l’ancienne '
          'instance et sera perdue.';
    }

    return '$actionCount modifications n’ont pas encore été envoyées à '
        'l’ancienne instance et seront perdues.';
  }
}
