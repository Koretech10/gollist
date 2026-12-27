import 'package:gollist/domain/user/value_object/session.dart';

/// Ouvre une session auprès d’une instance.
abstract interface class Authenticator {
  /// Lève LogInFailedException si l’instance refuse ou ne répond pas.
  Future<Session> logIn({
    required Uri instanceUrl,
    required String username,
    required String password,
  });
}
