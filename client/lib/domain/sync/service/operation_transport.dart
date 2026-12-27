import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Échange les opérations avec l’instance.
abstract interface class OperationTransport {
  /// Envoie un lot et renvoie les `id` des opérations confirmées, y compris
  /// celles que le serveur connaissait déjà.
  ///
  /// Lève SessionRefusedException si le jeton n’est plus accepté,
  /// PushFailedException pour tout autre échec.
  Future<Set<String>> push({
    required Session session,
    required List<Operation> operations,
  });
}
