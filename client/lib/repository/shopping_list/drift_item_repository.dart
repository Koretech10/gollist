import 'package:drift/drift.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/exception/unknown_sync_field_exception.dart';
import 'package:gollist/domain/sync/repository/synced_entity_repository.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/sync/value_object/synced_entity_state.dart';

/// Les articles de la base locale. Équivalent d’ItemWriter côté serveur.
class DriftItemRepository implements SyncedEntityRepository {
  DriftItemRepository(this._database);

  static const String entityType = 'Item';

  final GollistDatabase _database;

  @override
  String getEntityType() {
    return entityType;
  }

  @override
  Future<SyncedEntityState?> findState(String entityId) async {
    final Item? item = await _findItem(entityId);
    if (item == null) {
      return null;
    }

    return SyncedEntityState(
      entityType: entityType,
      fieldValues: <String, Object>{
        'category': item.categoryId,
        'label': item.label,
        'isChecked': item.isChecked,
        'position': item.position,
      },
      fieldHlcs: <String, Hlc>{
        'category': item.categoryHlc,
        'label': item.labelHlc,
        'isChecked': item.isCheckedHlc,
        'position': item.positionHlc,
      },
      deletedHlc: item.deletedHlc,
    );
  }

  @override
  Future<bool> canAttach(Operation operation) async {
    if (operation.kind == OperationKind.create) {
      final Map<String, Object?> createdValue =
          operation.value as Map<String, Object?>;

      return _hasCategory(
        categoryId: createdValue['category'] as String,
        shoppingListId: createdValue['shoppingList'] as String,
      );
    }
    if (operation.field != 'category') {
      return true;
    }

    final Item? item = await _findItem(operation.entityId);
    if (item == null) {
      return false;
    }

    return _hasCategory(
      categoryId: operation.value as String,
      shoppingListId: item.shoppingListId,
    );
  }

  @override
  Future<void> create(Operation operation) async {
    final Map<String, Object?> createdValue =
        operation.value as Map<String, Object?>;
    final bool isChecked = createdValue['isChecked'] as bool;

    await _database
        .into(_database.itemTable)
        .insert(
          ItemTableCompanion.insert(
            id: operation.entityId,
            shoppingListId: createdValue['shoppingList'] as String,
            categoryId: createdValue['category'] as String,
            categoryHlc: operation.hlc,
            label: createdValue['label'] as String,
            labelHlc: operation.hlc,
            isChecked: isChecked,
            isCheckedHlc: operation.hlc,
            checkedById: Value<String?>(_getCheckedById(operation, isChecked)),
            checkedAt: Value<DateTime?>(_getCheckedAt(operation, isChecked)),
            updatedById: operation.authorId,
            position: createdValue['position'] as String,
            positionHlc: operation.hlc,
          ),
        );
  }

  @override
  Future<void> writeField(Operation operation) async {
    ItemTableCompanion itemChange = _createFieldChange(operation);
    if (await _isLatestWrite(operation)) {
      itemChange = itemChange.copyWith(
        updatedById: Value<String>(operation.authorId),
      );
    }

    await _update(operation.entityId, itemChange);
  }

  @override
  Future<void> delete(Operation operation) async {
    await _update(
      operation.entityId,
      ItemTableCompanion(
        deletedAt: Value<DateTime?>(operation.getPerformedAt()),
        deletedHlc: Value<Hlc?>(operation.hlc),
      ),
    );
  }

  Future<Item?> _findItem(String itemId) async {
    return (_database.select(_database.itemTable)
          ..where(($ItemTableTable table) => table.id.equals(itemId)))
        .getSingleOrNull();
  }

  /// Une catégorie supprimée convient : l’article y reste rattaché
  /// (CLAUDE.md §7).
  Future<bool> _hasCategory({
    required String categoryId,
    required String shoppingListId,
  }) async {
    final Category? category =
        await (_database.select(_database.categoryTable)..where(
              ($CategoryTableTable table) => table.id.equals(categoryId),
            ))
            .getSingleOrNull();

    return category != null && category.shoppingListId == shoppingListId;
  }

  /// Une modification restée hors ligne peut arriver après une plus récente
  /// d’un autre champ : elle ne change pas l’auteur de la dernière
  /// modification de l’article. Même règle dans ItemWriter côté serveur.
  Future<bool> _isLatestWrite(Operation operation) async {
    final SyncedEntityState? currentState = await findState(operation.entityId);
    if (currentState == null) {
      return false;
    }

    return operation.hlc.compareTo(currentState.getLatestHlc()) >= 0;
  }

  Future<void> _update(String itemId, ItemTableCompanion itemChange) async {
    await (_database.update(_database.itemTable)
          ..where(($ItemTableTable table) => table.id.equals(itemId)))
        .write(itemChange);
  }

  ItemTableCompanion _createFieldChange(Operation operation) {
    final Value<Hlc> fieldHlc = Value<Hlc>(operation.hlc);

    switch (operation.field) {
      case 'category':
        return ItemTableCompanion(
          categoryId: Value<String>(operation.value as String),
          categoryHlc: fieldHlc,
        );
      case 'label':
        return ItemTableCompanion(
          label: Value<String>(operation.value as String),
          labelHlc: fieldHlc,
        );
      case 'isChecked':
        final bool isChecked = operation.value as bool;

        return ItemTableCompanion(
          isChecked: Value<bool>(isChecked),
          isCheckedHlc: fieldHlc,
          checkedById: Value<String?>(_getCheckedById(operation, isChecked)),
          checkedAt: Value<DateTime?>(_getCheckedAt(operation, isChecked)),
        );
      case 'position':
        return ItemTableCompanion(
          position: Value<String>(operation.value as String),
          positionHlc: fieldHlc,
        );
    }

    throw UnknownSyncFieldException.forEntityTypeAndField(
      entityType,
      operation.field ?? '',
    );
  }

  String? _getCheckedById(Operation operation, bool isChecked) {
    if (!isChecked) {
      return null;
    }

    return operation.authorId;
  }

  DateTime? _getCheckedAt(Operation operation, bool isChecked) {
    if (!isChecked) {
      return null;
    }

    return operation.getPerformedAt();
  }
}
