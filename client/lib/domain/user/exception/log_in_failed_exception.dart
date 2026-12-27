/// Une connexion qui n’a pas abouti. Le message est affiché tel quel à
/// l’utilisateur.
class LogInFailedException implements Exception {
  /// [reason] vient de l’instance : mauvais mot de passe, compte désactivé.
  LogInFailedException.forRefusal(String reason) : message = reason;

  LogInFailedException.forUnreachableInstance(Uri instanceUrl)
    : message =
          'Impossible de joindre ${instanceUrl.authority}. '
          'Vérifiez l’adresse et la connexion au réseau.';

  LogInFailedException.forStatusCode(int statusCode)
    : message = 'L’instance a répondu par une erreur ($statusCode).';

  LogInFailedException.forUnexpectedResponse(Uri instanceUrl)
    : message =
          '${instanceUrl.authority} ne répond pas comme une instance Gollist.';

  final String message;

  @override
  String toString() {
    return 'LogInFailedException : $message';
  }
}
