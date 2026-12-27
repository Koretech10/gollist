/// La session ouverte sur cet appareil : l’instance, son jeton et
/// l’utilisateur, auteur de toutes les opérations de l’appareil.
///
/// Pas de toString() : le jeton ne doit jamais finir dans un journal.
class Session {
  const Session({
    required this.instanceUrl,
    required this.token,
    required this.userId,
    required this.userName,
  });

  /// Racine de l’instance, sans chemin (`https://gollist.exemple.fr`).
  final Uri instanceUrl;
  final String token;
  final String userId;
  final String userName;
}
