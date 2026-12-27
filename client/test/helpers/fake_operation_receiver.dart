import 'package:gollist/domain/sync/service/operation_receiver.dart';
import 'package:gollist/domain/sync/value_object/recorded_operation.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// Réception factice pour les tests de l’interface, où une base drift
/// laisserait des minuteurs en cours : compte les rattrapages, et échoue à
/// la demande.
class FakeOperationReceiver implements OperationReceiver {
  int catchUpCount = 0;

  /// Levée à chaque rattrapage, tant qu’elle est renseignée.
  Exception? failure;

  /// Numéros de séquence des opérations publiées, dans l’ordre de réception.
  final List<int> publishedSequences = <int>[];

  /// Vrai s’il manque toujours une opération avant un lot publié.
  bool isMissingOperations = false;

  @override
  Future<void> catchUp(Session session) async {
    catchUpCount++;
    final Exception? currentFailure = failure;
    if (currentFailure != null) {
      throw currentFailure;
    }
  }

  @override
  Future<bool> receivePublished(
    List<RecordedOperation> publishedOperations,
  ) async {
    for (final RecordedOperation publishedOperation in publishedOperations) {
      publishedSequences.add(publishedOperation.serverSequence);
    }

    return !isMissingOperations;
  }
}
