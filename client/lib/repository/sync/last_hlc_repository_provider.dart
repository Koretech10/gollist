import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/database/gollist_database_provider.dart';
import 'package:gollist/domain/sync/repository/last_hlc_repository.dart';
import 'package:gollist/repository/sync/drift_last_hlc_repository.dart';

final Provider<LastHlcRepository> lastHlcRepositoryProvider =
    Provider<LastHlcRepository>((Ref ref) {
      return DriftLastHlcRepository(ref.watch(gollistDatabaseProvider));
    });
