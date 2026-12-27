/// Le serveur n’accepte plus le jeton de la session : expiré, révoqué, ou
/// compte désactivé. Il faut se reconnecter.
class SessionRefusedException implements Exception {
  SessionRefusedException.forInstance(Uri instanceUrl)
    : message = '${instanceUrl.authority} refuse la session de cet appareil.';

  final String message;

  @override
  String toString() {
    return 'SessionRefusedException : $message';
  }
}
