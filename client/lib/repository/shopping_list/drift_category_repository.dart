import 'package:drift/drift.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/exception/unknown_sync_field_exception.dart';
import 'package:gollist/domain/sync/repository/synced_entity_repository.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/sync/value_object/synced_entity_state.dart';

/// Les catégories de la base locale. Équivalent de CategoryWriter côté
/// serveur.
class DriftCategoryRepository implements SyncedEntityRepository {
  DriftCategoryRepository(this._database);

  static const String entityType = 'Category';

  final GollistDatabase _database;

  @override
  String getEntityType() {
    return entityType;
  }

  @override
  Future<SyncedEntityState?> findState(String entityId) async {
    final Category? category =
        await (_database.select(_database.categoryTable)
              ..where(($CategoryTableTable table) => table.id.equals(entityId)))
            .getSingleOrNull();
    if (category == null) {
      return null;
    }

    return SyncedEntityState(
      entityType: entityType,
      fieldValues: <String, Object>{
        'name': category.name,
        'position': category.position,
      },
      fieldHlcs: <String, Hlc>{
        'name': category.nameHlc,
        'position': category.positionHlc,
      },
      deletedHlc: category.deletedHlc,
    );
  }

  @override
  Future<bool> canAttach(Operation operation) async {
    if (operation.kind != OperationKind.create) {
      return true;
    }

    final Map<String, Object?> createdValue =
        operation.value as Map<String, Object?>;
    final String shoppingListId = createdValue['shoppingList'] as String;
    final ShoppingList? shoppingList =
        await (_database.select(_database.shoppingListTable)..where(
              ($ShoppingListTableTable table) =>
                  table.id.equals(shoppingListId),
            ))
            .getSingleOrNull();

    return shoppingList != null;
  }

  @override
  Future<void> create(Operation operation) async {
    final Map<String, Object?> createdValue =
        operation.value as Map<String, Object?>;

    await _database
        .into(_database.categoryTable)
        .insert(
          CategoryTableCompanion.insert(
            id: operation.entityId,
            shoppingListId: createdValue['shoppingList'] as String,
            name: createdValue['name'] as String,
            nameHlc: operation.hlc,
            position: createdValue['position'] as String,
            positionHlc: operation.hlc,
            isDefault: createdValue['isDefault'] as bool,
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
      CategoryTableCompanion(
        deletedAt: Value<DateTime?>(operation.getPerformedAt()),
        deletedHlc: Value<Hlc?>(operation.hlc),
      ),
    );
  }

  Future<void> _update(
    String categoryId,
    CategoryTableCompanion categoryChange,
  ) async {
    await (_database.update(_database.categoryTable)
          ..where(($CategoryTableTable table) => table.id.equals(categoryId)))
        .write(categoryChange);
  }

  CategoryTableCompanion _createFieldChange(Operation operation) {
    final Value<Hlc> fieldHlc = Value<Hlc>(operation.hlc);

    switch (operation.field) {
      case 'name':
        return CategoryTableCompanion(
          name: Value<String>(operation.value as String),
          nameHlc: fieldHlc,
        );
      case 'position':
        return CategoryTableCompanion(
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
