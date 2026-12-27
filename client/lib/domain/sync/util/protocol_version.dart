/// Version du protocole de synchronisation que parle cette application : le
/// format des opérations, des réponses et des messages Mercure.
///
/// Elle augmente, avec ProtocolVersion côté serveur, à chaque changement
/// qu’une application plus ancienne ne saurait pas lire ou écrire
/// (docs/normes/commun.md §2).
class ProtocolVersion {
  static const int current = 1;
}
