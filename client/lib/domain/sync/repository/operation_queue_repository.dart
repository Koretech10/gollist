import 'package:gollist/domain/sync/value_object/operation.dart';

/// La file des opérations de l’appareil que le serveur n’a pas encore
/// confirmées.
abstract interface class OperationQueueRepository {
  Future<void> add(Operation operation);
}
