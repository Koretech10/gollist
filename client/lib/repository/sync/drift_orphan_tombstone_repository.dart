import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/repository/orphan_tombstone_repository.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';

class DriftOrphanTombstoneRepository implements OrphanTombstoneRepository {
  DriftOrphanTombstoneRepository(this._database);

  final GollistDatabase _database;

  @override
  Future<bool> hasTombstone(String entityId) async {
    final OrphanTombstone? orphanTombstone =
        await (_database.select(_database.orphanTombstoneTable)..where(
              ($OrphanTombstoneTableTable table) =>
                  table.entityId.equals(entityId),
            ))
            .getSingleOrNull();

    return orphanTombstone != null;
  }

  @override
  Future<void> add(Operation operation) async {
    await _database
        .into(_database.orphanTombstoneTable)
        .insert(
          OrphanTombstoneTableCompanion.insert(
            entityId: operation.entityId,
            entityType: operation.entityType,
            deletedAt: operation.getPerformedAt(),
            deletedHlc: operation.hlc,
          ),
        );
  }
}
