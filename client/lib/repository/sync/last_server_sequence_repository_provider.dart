import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/database/gollist_database_provider.dart';
import 'package:gollist/domain/sync/repository/last_server_sequence_repository.dart';
import 'package:gollist/repository/sync/drift_last_server_sequence_repository.dart';

final Provider<LastServerSequenceRepository>
lastServerSequenceRepositoryProvider = Provider<LastServerSequenceRepository>((
  Ref ref,
) {
  return DriftLastServerSequenceRepository(ref.watch(gollistDatabaseProvider));
});
