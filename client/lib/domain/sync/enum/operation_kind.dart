import 'package:gollist/domain/sync/exception/unknown_operation_kind_exception.dart';

/// Genre d’une opération, transporté par son champ kind et jamais déduit de
/// field ou de value (CLAUDE.md §7).
enum OperationKind {
  create('create'),
  update('update'),
  delete('delete');

  const OperationKind(this.value);

  /// Valeur du protocole, la même que OperationKind côté serveur.
  final String value;

  /// Lève [UnknownOperationKindException] pour une valeur hors du protocole.
  static OperationKind fromValue(String value) {
    for (final OperationKind operationKind in OperationKind.values) {
      if (operationKind.value == value) {
        return operationKind;
      }
    }

    throw UnknownOperationKindException.forValue(value);
  }
}
