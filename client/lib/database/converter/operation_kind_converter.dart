import 'package:drift/drift.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';

/// Colonne qui stocke la valeur d’un OperationKind. `textEnum()` de drift ne
/// convient pas : il stocke le nom Dart du cas, pas la valeur du protocole
/// (docs/normes/client.md §4).
class OperationKindConverter extends TypeConverter<OperationKind, String> {
  const OperationKindConverter();

  @override
  OperationKind fromSql(String fromDb) {
    return OperationKind.fromValue(fromDb);
  }

  @override
  String toSql(OperationKind value) {
    return value.value;
  }
}
