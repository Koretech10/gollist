/// Un envoi d’opérations qui n’a pas abouti. Elles restent dans la file : le
/// serveur en a peut-être enregistré, et les reconnaîtra au prochain envoi.
class PushFailedException implements Exception {
  PushFailedException.forUnreachableInstance(Uri instanceUrl)
    : message = 'Impossible de joindre ${instanceUrl.authority}.';

  PushFailedException.forStatusCode(int statusCode)
    : message = 'L’instance a répondu à l’envoi par une erreur ($statusCode).';

  PushFailedException.forUnexpectedResponse(Uri instanceUrl)
    : message =
          'La réponse de ${instanceUrl.authority} à l’envoi est illisible.';

  PushFailedException.forMissingReceipts(int operationCount)
    : message =
          'L’instance n’a confirmé aucune des $operationCount opérations '
          'envoyées.';

  final String message;

  @override
  String toString() {
    return 'PushFailedException : $message';
  }
}
