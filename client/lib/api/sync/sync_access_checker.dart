import 'package:gollist/domain/sync/exception/outdated_application_exception.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:http/http.dart' as http;

/// Refus communs à toutes les requêtes de synchronisation.
class SyncAccessChecker {
  const SyncAccessChecker();

  /// Lève SessionRefusedException si le jeton n’est plus accepté,
  /// OutdatedApplicationException si l’application est trop ancienne.
  void check(http.Response response, Uri instanceUrl) {
    switch (response.statusCode) {
      case 401:
        throw SessionRefusedException.forInstance(instanceUrl);
      case 426:
        throw OutdatedApplicationException.forInstance(instanceUrl);
    }
  }
}
