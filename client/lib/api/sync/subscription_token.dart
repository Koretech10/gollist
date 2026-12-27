/// Jeton d’abonnement au hub Mercure, valable 10 minutes, et les sujets
/// qu’il autorise.
///
/// Pas de toString() : le jeton ne doit jamais finir dans un journal.
class SubscriptionToken {
  const SubscriptionToken({required this.token, required this.topics});

  final String token;
  final List<String> topics;
}
