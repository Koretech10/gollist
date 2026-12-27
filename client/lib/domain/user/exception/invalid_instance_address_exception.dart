/// Une adresse d’instance inutilisable. Le message est affiché tel quel à
/// l’utilisateur.
class InvalidInstanceAddressException implements Exception {
  InvalidInstanceAddressException.forMalformedAddress()
    : message = 'L’adresse n’est pas valide. Exemple : gollist.exemple.fr';

  InvalidInstanceAddressException.forInsecureAddress()
    : message = 'L’adresse doit commencer par https://.';

  final String message;

  @override
  String toString() {
    return 'InvalidInstanceAddressException : $message';
  }
}
