import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/sync/value_object/operation_catch_up.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Échange les opérations avec l’instance.
abstract interface class OperationTransport {
  /// Envoie un lot et renvoie les `id` des opérations confirmées, y compris
  /// celles que le serveur connaissait déjà.
  ///
  /// Lève SessionRefusedException si le jeton n’est plus accepté,
  /// OutdatedApplicationException si l’application est trop ancienne,
  /// PushFailedException pour tout autre échec.
  Future<Set<String>> push({
    required Session session,
    required List<Operation> operations,
  });

  /// Demande les opérations que le serveur a enregistrées après
  /// [lastKnownSequence], 0 pour toutes.
  ///
  /// Lève SessionRefusedException si le jeton n’est plus accepté,
  /// OutdatedApplicationException si l’application est trop ancienne,
  /// FullResyncRequiredException si le journal ne remonte pas assez loin,
  /// CatchUpFailedException pour tout autre échec.
  Future<OperationCatchUp> catchUp({
    required Session session,
    required int lastKnownSequence,
  });
}
