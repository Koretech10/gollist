import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/database/gollist_database_provider.dart';
import 'package:gollist/domain/sync/repository/orphan_tombstone_repository.dart';
import 'package:gollist/repository/sync/drift_orphan_tombstone_repository.dart';

final Provider<OrphanTombstoneRepository> orphanTombstoneRepositoryProvider =
    Provider<OrphanTombstoneRepository>((Ref ref) {
      return DriftOrphanTombstoneRepository(ref.watch(gollistDatabaseProvider));
    });
