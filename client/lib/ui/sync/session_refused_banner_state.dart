import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/sync/enum/sync_status.dart';
import 'package:gollist/ui/sync/session_refused_banner.dart';
import 'package:gollist/ui/sync/sync_status_provider.dart';
import 'package:gollist/ui/user/log_in_screen.dart';
import 'package:material_ui/material_ui.dart';

class SessionRefusedBannerState extends ConsumerState<SessionRefusedBanner> {
  /// Limite des écrans étroits de Material 3.
  static const double _compactWidth = 600;
  static const Text _message = Text(
    'Veuillez vous reconnecter pour rester synchronisé avec vos listes.',
  );
  static const String _actionLabel = 'Se reconnecter';

  bool _isBannerShown = false;
  bool _isShownAtBottom = false;

  @override
  Widget build(BuildContext context) {
    final bool isSessionRefused =
        ref.watch(syncStatusProvider) == SyncStatus.sessionRefused;
    final bool isCompact = MediaQuery.sizeOf(context).width < _compactWidth;

    if (isSessionRefused != _isBannerShown || isCompact != _isShownAtBottom) {
      _isBannerShown = isSessionRefused;
      _isShownAtBottom = isCompact;
      // Un bandeau s’affiche par un appel, interdit pendant build().
      WidgetsBinding.instance.addPostFrameCallback((Duration _) {
        _refreshBanner();
      });
    }

    return widget.child;
  }

  void _refreshBanner() {
    if (!mounted) {
      return;
    }

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    messenger.removeCurrentMaterialBanner();
    if (!_isBannerShown) {
      return;
    }

    if (_isShownAtBottom) {
      messenger.showSnackBar(
        SnackBar(
          content: _message,
          action: SnackBarAction(
            label: _actionLabel,
            onPressed: _openLogInScreen,
          ),
          // Affiché tant que la session est refusée.
          persist: true,
          dismissDirection: DismissDirection.none,
        ),
      );
    } else {
      messenger.showMaterialBanner(
        MaterialBanner(
          content: _message,
          actions: <Widget>[
            TextButton(
              onPressed: _openLogInScreen,
              child: const Text(_actionLabel),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _openLogInScreen() async {
    final bool? hasLoggedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (BuildContext _) => const LogInScreen()),
    );

    // Un SnackBar disparaît quand on touche son bouton : il revient si
    // l’utilisateur a renoncé à se reconnecter.
    if (hasLoggedIn != true) {
      _refreshBanner();
    }
  }
}
