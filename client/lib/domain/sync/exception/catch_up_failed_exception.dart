/// Un rattrapage qui n’a pas abouti. Les opérations déjà appliquées le
/// restent : le suivant reprend après elles.
class CatchUpFailedException implements Exception {
  CatchUpFailedException.forUnreachableInstance(Uri instanceUrl)
    : message = 'Impossible de joindre ${instanceUrl.authority}.';

  CatchUpFailedException.forStatusCode(int statusCode)
    : message =
          'L’instance a répondu au rattrapage par une erreur ($statusCode).';

  CatchUpFailedException.forUnexpectedResponse(Uri instanceUrl)
    : message =
          'La réponse de ${instanceUrl.authority} au rattrapage est '
          'illisible.';

  CatchUpFailedException.forMissingOperation(int serverSequence)
    : message = 'Il manque l’opération n° $serverSequence au rattrapage.';

  final String message;

  @override
  String toString() {
    return 'CatchUpFailedException : $message';
  }
}
