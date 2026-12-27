import 'package:gollist/domain/sync/exception/push_failed_exception.dart';
import 'package:gollist/domain/sync/repository/operation_queue_repository.dart';
import 'package:gollist/domain/sync/service/operation_transport.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Vide la file vers le serveur, par lots, de la plus ancienne opération à
/// la plus récente.
///
/// Une opération ne quitte la file qu’une fois confirmée : après une coupure,
/// elle repart telle quelle, et son `id` évite tout doublon côté serveur.
class OperationQueueSender {
  OperationQueueSender({
    required this._operationQueueRepository,
    required this._operationTransport,
  });

  /// Assez petit pour qu’un lot passe sur un réseau lent avant le délai
  /// d’attente ; une coupure ne fait renvoyer qu’un lot.
  static const int maxBatchSize = 200;

  final OperationQueueRepository _operationQueueRepository;
  final OperationTransport _operationTransport;

  /// Se termine quand la file est vide, ou lève l’exception du transport à
  /// la première erreur. À ne pas lancer deux fois en même temps.
  Future<void> send(Session session) async {
    while (true) {
      // Le serveur refuse tout un lot pour une seule opération d’un autre
      // auteur : celles d’un compte précédent attendent son retour.
      final List<Operation> operationBatch = await _operationQueueRepository
          .findOldestOperations(
            authorId: session.userId,
            maxCount: maxBatchSize,
          );
      if (operationBatch.isEmpty) {
        return;
      }

      final Set<String> confirmedOperationIds = await _operationTransport.push(
        session: session,
        operations: operationBatch,
      );
      final Set<String> sentOperationIds = <String>{
        for (final Operation operation in operationBatch) operation.id,
      };
      final Set<String> removableOperationIds = sentOperationIds.intersection(
        confirmedOperationIds,
      );
      // Sans confirmation, le même lot repartirait sans fin.
      if (removableOperationIds.isEmpty) {
        throw PushFailedException.forMissingReceipts(operationBatch.length);
      }

      await _operationQueueRepository.remove(removableOperationIds);
    }
  }
}
