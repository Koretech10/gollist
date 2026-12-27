import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';

/// Crée les opérations reçues des tests. Une création complète les champs
/// que le test ne donne pas, comme ResolutionThroughApiScenarioTest côté
/// serveur.
class OperationFactory {
  static const String shoppingListId = '01JFZ9A0000000000000000099';
  static const String categoryId = '01JFZ9C0000000000000000099';
  static const String defaultAuthorId = '01JFZ9A0000000000000000001';

  int _operationCount = 0;

  Operation create({
    required String entityType,
    required String entityId,
    required String hlc,
    Map<String, Object?> fieldValues = const <String, Object?>{},
    String authorId = defaultAuthorId,
  }) {
    return _createOperation(
      kind: OperationKind.create,
      entityType: entityType,
      entityId: entityId,
      value: <String, Object?>{
        ..._getDefaultValues(entityType),
        ...fieldValues,
      },
      hlc: hlc,
      authorId: authorId,
    );
  }

  Operation update({
    required String entityType,
    required String entityId,
    required String field,
    required Object? value,
    required String hlc,
    String authorId = defaultAuthorId,
  }) {
    return _createOperation(
      kind: OperationKind.update,
      entityType: entityType,
      entityId: entityId,
      field: field,
      value: value,
      hlc: hlc,
      authorId: authorId,
    );
  }

  Operation delete({
    required String entityType,
    required String entityId,
    required String hlc,
    String authorId = defaultAuthorId,
  }) {
    return _createOperation(
      kind: OperationKind.delete,
      entityType: entityType,
      entityId: entityId,
      hlc: hlc,
      authorId: authorId,
    );
  }

  Operation _createOperation({
    required OperationKind kind,
    required String entityType,
    required String entityId,
    required String hlc,
    required String authorId,
    String? field,
    Object? value,
  }) {
    _operationCount++;
    final String operationId =
        '01JFZA${_operationCount.toString().padLeft(20, '0')}';

    return Operation(
      id: operationId,
      actionId: operationId,
      authorId: authorId,
      kind: kind,
      entityType: entityType,
      entityId: entityId,
      field: field,
      value: value,
      hlc: Hlc.fromString(hlc),
      // Le client ne s’en sert pas : seul le serveur détecte les écrasements.
      previousHlc: null,
    );
  }

  Map<String, Object?> _getDefaultValues(String entityType) {
    switch (entityType) {
      case 'ShoppingList':
        return <String, Object?>{
          'name': 'Courses',
          'isArchived': false,
          'position': 'a0',
        };
      case 'Category':
        return <String, Object?>{
          'shoppingList': shoppingListId,
          'name': 'Frais',
          'position': 'a0',
          'isDefault': false,
        };
      case 'Item':
        return <String, Object?>{
          'shoppingList': shoppingListId,
          'category': categoryId,
          'label': 'lait',
          'isChecked': false,
          'position': 'a0',
        };
    }

    throw StateError('Type d’entité inconnu : $entityType.');
  }
}
