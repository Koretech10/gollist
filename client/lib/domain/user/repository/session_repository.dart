import 'package:gollist/domain/user/value_object/session.dart';

/// Garde la session d’un lancement de l’application à l’autre.
abstract interface class SessionRepository {
  /// Renvoie `null` si aucune session n’est ouverte.
  Future<Session?> findSession();

  /// Remplace la session précédente.
  Future<void> saveSession(Session session);
}
