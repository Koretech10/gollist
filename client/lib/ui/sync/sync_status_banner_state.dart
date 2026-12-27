import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/sync/enum/sync_status.dart';
import 'package:gollist/ui/sync/sync_status_banner.dart';
import 'package:gollist/ui/sync/sync_status_provider.dart';
import 'package:gollist/ui/user/log_in_screen.dart';
import 'package:material_ui/material_ui.dart';

class SyncStatusBannerState extends ConsumerState<SyncStatusBanner> {
  /// Limite des écrans étroits de Material 3.
  static const double _compactWidth = 600;

  SyncStatus _shownStatus = SyncStatus.active;
  bool _isShownAtBottom = false;

  @override
  Widget build(BuildContext context) {
    final SyncStatus syncStatus = ref.watch(syncStatusProvider);
    final bool isCompact = MediaQuery.sizeOf(context).width < _compactWidth;

    if (syncStatus != _shownStatus || isCompact != _isShownAtBottom) {
      _shownStatus = syncStatus;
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

    _hideBanner();
    switch (_shownStatus) {
      case SyncStatus.active:
        break;
      case SyncStatus.sessionRefused:
        _showBanner(
          message:
              'Veuillez vous reconnecter pour rester synchronisé avec vos '
              'listes.',
          actionLabel: 'Se reconnecter',
          onAction: _openLogInScreen,
        );
      case SyncStatus.applicationOutdated:
        _showBanner(
          message:
              'Veuillez mettre à jour l’application pour rester synchronisé '
              'avec vos listes.',
          actionLabel: 'Masquer',
          onAction: _hideBanner,
        );
    }
  }

  void _hideBanner() {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    messenger.removeCurrentMaterialBanner();
  }

  void _showBanner({
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    if (_isShownAtBottom) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(label: actionLabel, onPressed: onAction),
          // Affiché tant que la synchronisation est arrêtée.
          persist: true,
          dismissDirection: DismissDirection.none,
        ),
      );
    } else {
      messenger.showMaterialBanner(
        MaterialBanner(
          content: Text(message),
          actions: <Widget>[
            TextButton(onPressed: onAction, child: Text(actionLabel)),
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
