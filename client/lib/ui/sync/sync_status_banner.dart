import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/ui/sync/sync_status_banner_state.dart';
import 'package:material_ui/material_ui.dart';

/// Signale que la synchronisation est arrêtée et ce qu’il faut faire, se
/// reconnecter ou mettre à jour l’application, sans empêcher d’utiliser
/// [child] : en bas sur un écran étroit, à portée du pouce, en haut sinon.
///
/// À placer dans le Scaffold d’un ScaffoldMessenger propre à l’écran : celui
/// de l’application afficherait aussi le bandeau sur l’écran de connexion.
class SyncStatusBanner extends ConsumerStatefulWidget {
  const SyncStatusBanner({required this.child, super.key});

  final Widget child;

  @override
  SyncStatusBannerState createState() {
    return SyncStatusBannerState();
  }
}
