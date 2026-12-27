import 'package:gollist/domain/sync/value_object/operation.dart';

/// La file des opérations de l’appareil que le serveur n’a pas encore
/// confirmées.
abstract interface class OperationQueueRepository {
  Future<void> add(Operation operation);

  /// Les plus anciennes opérations d’un auteur, dans l’ordre de leur HLC.
  Future<List<Operation>> findOldestOperations({
    required String authorId,
    required int maxCount,
  });

  /// Nombre d’opérations d’un auteur en attente, émis tout de suite puis à
  /// chaque changement de la file.
  Stream<int> watchOperationCount(String authorId);

  /// Nombre d’actions en attente, tous auteurs confondus. Une action de
  /// l’utilisateur peut produire plusieurs opérations.
  Future<int> countActions();

  /// À n’appeler que pour des opérations confirmées par le serveur.
  Future<void> remove(Set<String> operationIds);
}
