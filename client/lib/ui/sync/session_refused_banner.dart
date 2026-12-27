import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/ui/sync/session_refused_banner_state.dart';
import 'package:material_ui/material_ui.dart';

/// Propose de se reconnecter quand le serveur refuse la session, sans
/// empêcher d’utiliser [child] : en bas sur un écran étroit, à portée du
/// pouce, en haut sinon.
///
/// À placer dans le Scaffold d’un ScaffoldMessenger propre à l’écran : celui
/// de l’application afficherait aussi le bandeau sur l’écran de connexion.
class SessionRefusedBanner extends ConsumerStatefulWidget {
  const SessionRefusedBanner({required this.child, super.key});

  final Widget child;

  @override
  SessionRefusedBannerState createState() {
    return SessionRefusedBannerState();
  }
}
