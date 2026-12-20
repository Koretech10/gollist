import 'package:gollist/domain/sync/enum/entity_resolution.dart';
import 'package:gollist/domain/sync/enum/entity_status.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';

/// Cas de test de l’EntityResolver : un genre d’opération reçu face à
/// l’état de son entité, et la décision attendue.
class EntityOperationCase {
  EntityOperationCase({
    required this.description,
    required this.operationKind,
    required this.entityStatus,
    required this.expectedResolution,
  });

  final String description;
  final OperationKind operationKind;
  final EntityStatus entityStatus;
  final EntityResolution expectedResolution;
}
