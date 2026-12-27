import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:gollist/domain/user/repository/session_repository.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Garde la session dans le stockage sécurisé de l’appareil, chiffré par une
/// clé du système (Keystore sur Android), et non dans la base locale.
class SecureSessionRepository implements SessionRepository {
  SecureSessionRepository(this._secureStorage);

  static const String _sessionKey = 'session';

  final FlutterSecureStorage _secureStorage;

  @override
  Future<Session?> findSession() async {
    final String? storedSession = await _secureStorage.read(key: _sessionKey);
    if (storedSession == null) {
      return null;
    }

    final Map<String, dynamic> sessionData =
        jsonDecode(storedSession) as Map<String, dynamic>;

    return Session(
      instanceUrl: Uri.parse(sessionData['instanceUrl'] as String),
      token: sessionData['token'] as String,
      userId: sessionData['userId'] as String,
      userName: sessionData['userName'] as String,
    );
  }

  @override
  Future<void> saveSession(Session session) async {
    // Une seule valeur : une écriture interrompue ne laisse pas un jeton
    // sans son utilisateur.
    await _secureStorage.write(
      key: _sessionKey,
      value: jsonEncode(<String, String>{
        'instanceUrl': session.instanceUrl.toString(),
        'token': session.token,
        'userId': session.userId,
        'userName': session.userName,
      }),
    );
  }
}
