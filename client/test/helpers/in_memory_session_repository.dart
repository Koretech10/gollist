import 'package:gollist/domain/user/repository/session_repository.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Garde la session en mémoire, à la place du stockage sécurisé.
class InMemorySessionRepository implements SessionRepository {
  InMemorySessionRepository([this.storedSession]);

  Session? storedSession;

  @override
  Future<Session?> findSession() async {
    return storedSession;
  }

  @override
  Future<void> saveSession(Session session) async {
    storedSession = session;
  }
}
