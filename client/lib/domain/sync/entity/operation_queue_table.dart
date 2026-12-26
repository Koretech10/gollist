import 'package:drift/drift.dart';
import 'package:gollist/database/converter/hlc_converter.dart';
import 'package:gollist/database/converter/operation_kind_converter.dart';

/// La file des opérations de l’appareil que le serveur n’a pas encore
/// confirmées. Aucune migration ne doit la perdre (docs/normes/client.md §5).
///
/// Leur ordre est celui de leur HLC, toujours croissant sur un appareil.
/// L’identifiant de l’appareil n’est pas répété : le HLC le contient.
@DataClassName('QueuedOperation')
class OperationQueueTable extends Table {
  @override
  String get tableName => 'operation_queue';

  late final TextColumn id = text()();

  /// Commun aux opérations d’une même action de l’utilisateur (F13).
  late final TextColumn actionId = text()();

  late final TextColumn authorId = text()();

  late final TextColumn kind = text().map(const OperationKindConverter())();

  late final TextColumn entityType = text()();
  late final TextColumn entityId = text()();

  /// Renseigné pour une modification seulement.
  late final TextColumn field = text().nullable()();

  /// Valeur encodée en JSON, vide pour une suppression.
  late final TextColumn value = text().nullable()();

  late final TextColumn hlc = text().map(const HlcConverter()).unique()();

  /// Vide pour une création.
  late final TextColumn previousHlc = text()
      .map(const HlcConverter())
      .nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
