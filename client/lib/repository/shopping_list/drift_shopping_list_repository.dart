import 'package:drift/drift.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/exception/unknown_sync_field_exception.dart';
import 'package:gollist/domain/sync/repository/synced_entity_repository.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/sync/value_object/synced_entity_state.dart';

/// Les listes de la base locale. Équivalent de ShoppingListWriter côté
/// serveur.
class DriftShoppingListRepository implements SyncedEntityRepository {
  DriftShoppingListRepository(this._database);

  static const String entityType = 'ShoppingList';

  final GollistDatabase _database;

  @override
  String getEntityType() {
    return entityType;
  }

  @override
  Future<SyncedEntityState?> findState(String entityId) async {
    final ShoppingList? shoppingList =
        await (_database.select(_database.shoppingListTable)..where(
              ($ShoppingListTableTable table) => table.id.equals(entityId),
            ))
            .getSingleOrNull();
    if (shoppingList == null) {
      return null;
    }

    return SyncedEntityState(
      entityType: entityType,
      fieldValues: <String, Object>{
        'name': shoppingList.name,
        'isArchived': shoppingList.isArchived,
        'position': shoppingList.position,
      },
      fieldHlcs: <String, Hlc>{
        'name': shoppingList.nameHlc,
        'isArchived': shoppingList.isArchivedHlc,
        'position': shoppingList.positionHlc,
      },
      deletedHlc: shoppingList.deletedHlc,
    );
  }

  /// Une liste ne se rattache à rien.
  @override
  Future<bool> canAttach(Operation operation) async {
    return true;
  }

  @override
  Future<void> create(Operation operation) async {
    final Map<String, Object?> createdValue =
        operation.value as Map<String, Object?>;

    await _database
        .into(_database.shoppingListTable)
        .insert(
          ShoppingListTableCompanion.insert(
            id: operation.entityId,
            name: createdValue['name'] as String,
            nameHlc: operation.hlc,
            isArchived: createdValue['isArchived'] as bool,
            isArchivedHlc: operation.hlc,
            position: createdValue['position'] as String,
            positionHlc: operation.hlc,
          ),
        );
  }

  @override
  Future<void> writeField(Operation operation) async {
    await _update(operation.entityId, _createFieldChange(operation));
  }

  @override
  Future<void> delete(Operation operation) async {
    await _update(
      operation.entityId,
      ShoppingListTableCompanion(
        deletedAt: Value<DateTime?>(operation.getPerformedAt()),
        deletedHlc: Value<Hlc?>(operation.hlc),
      ),
    );
  }

  Future<void> _update(
    String shoppingListId,
    ShoppingListTableCompanion shoppingListChange,
  ) async {
    await (_database.update(_database.shoppingListTable)..where(
          ($ShoppingListTableTable table) => table.id.equals(shoppingListId),
        ))
        .write(shoppingListChange);
  }

  ShoppingListTableCompanion _createFieldChange(Operation operation) {
    final Value<Hlc> fieldHlc = Value<Hlc>(operation.hlc);

    switch (operation.field) {
      case 'name':
        return ShoppingListTableCompanion(
          name: Value<String>(operation.value as String),
          nameHlc: fieldHlc,
        );
      case 'isArchived':
        return ShoppingListTableCompanion(
          isArchived: Value<bool>(operation.value as bool),
          isArchivedHlc: fieldHlc,
        );
      case 'position':
        return ShoppingListTableCompanion(
          position: Value<String>(operation.value as String),
          positionHlc: fieldHlc,
        );
    }

    throw UnknownSyncFieldException.forEntityTypeAndField(
      entityType,
      operation.field ?? '',
    );
  }
}
