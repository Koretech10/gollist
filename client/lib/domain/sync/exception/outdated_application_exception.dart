/// Le serveur est plus récent que l’application : plus rien ne doit être
/// envoyé ni reçu avant sa mise à jour (CLAUDE.md §7).
class OutdatedApplicationException implements Exception {
  OutdatedApplicationException.forInstance(Uri instanceUrl)
    : message =
          '${instanceUrl.authority} demande une application plus récente.';

  OutdatedApplicationException.forUnknownContent(String reason)
    : message = 'Le serveur envoie un contenu inconnu : $reason';

  final String message;

  @override
  String toString() {
    return 'OutdatedApplicationException : $message';
  }
}
