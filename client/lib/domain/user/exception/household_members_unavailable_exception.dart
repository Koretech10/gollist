/// Le serveur n’a pas donné la liste des membres du foyer. Sans gravité :
/// l’appareil garde celle qu’il a, et la redemandera.
class HouseholdMembersUnavailableException implements Exception {
  HouseholdMembersUnavailableException.forUnreachableInstance(Uri instanceUrl)
    : message = 'Impossible de joindre ${instanceUrl.authority}.';

  HouseholdMembersUnavailableException.forStatusCode(int statusCode)
    : message =
          'L’instance a répondu à la demande des membres du foyer par une '
          'erreur ($statusCode).';

  HouseholdMembersUnavailableException.forUnexpectedResponse(Uri instanceUrl)
    : message =
          'La réponse de ${instanceUrl.authority} sur les membres du foyer '
          'est illisible.';

  final String message;

  @override
  String toString() {
    return 'HouseholdMembersUnavailableException : $message';
  }
}
