import 'package:drift/drift.dart';
import 'package:gollist/database/converter/hlc_converter.dart';

/// Les suppressions d’entités que l’appareil ne connaît pas, comme l’entité
/// OrphanTombstone du serveur : une création reçue ensuite ne les fait pas
/// réapparaître (CLAUDE.md §7).
@DataClassName('OrphanTombstone')
class OrphanTombstoneTable extends Table {
  @override
  String get tableName => 'orphan_tombstone';

  late final TextColumn entityId = text()();

  /// Type de l’entité dans le protocole.
  late final TextColumn entityType = text()();

  late final DateTimeColumn deletedAt = dateTime()();
  late final TextColumn deletedHlc = text().map(const HlcConverter())();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{entityId};
}
