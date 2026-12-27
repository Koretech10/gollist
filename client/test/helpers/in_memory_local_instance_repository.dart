import 'package:gollist/domain/sync/repository/local_instance_repository.dart';

/// Retient l’instance en mémoire et compte les effacements demandés.
class InMemoryLocalInstanceRepository implements LocalInstanceRepository {
  InMemoryLocalInstanceRepository([this.instanceUrl]);

  Uri? instanceUrl;
  int eraseCount = 0;

  @override
  Future<Uri?> findInstanceUrl() async {
    return instanceUrl;
  }

  @override
  Future<void> eraseForInstance(Uri instanceUrl) async {
    this.instanceUrl = instanceUrl;
    eraseCount++;
  }
}
