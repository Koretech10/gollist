/// Un abonnement au temps réel qui n’a pas abouti, ou un message publié
/// illisible. Rien n’est perdu : le rattrapage qui suit le prochain
/// abonnement apporte ce qui manque.
class SubscriptionFailedException implements Exception {
  SubscriptionFailedException.forUnreachableInstance(Uri instanceUrl)
    : message = 'Impossible de joindre ${instanceUrl.authority}.';

  SubscriptionFailedException.forStatusCode(int statusCode)
    : message =
          'L’instance a répondu à l’abonnement par une erreur ($statusCode).';

  SubscriptionFailedException.forUnexpectedResponse(Uri instanceUrl)
    : message =
          'La réponse de ${instanceUrl.authority} à l’abonnement est '
          'illisible.';

  SubscriptionFailedException.forUnreadableMessage(Uri instanceUrl)
    : message = '${instanceUrl.authority} a publié un message illisible.';

  final String message;

  @override
  String toString() {
    return 'SubscriptionFailedException : $message';
  }
}
