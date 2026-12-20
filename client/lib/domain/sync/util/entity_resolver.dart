import 'package:gollist/domain/sync/enum/entity_resolution.dart';
import 'package:gollist/domain/sync/enum/entity_status.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';

/// Résout une opération reçue face à l’état de son entité, avant toute
/// résolution par champ (FieldResolver). La suppression gagne toujours,
/// même contre une modification plus récente : une entité supprimée le
/// reste, et une modification ne crée jamais d’entité. Le serveur, qui fait
/// foi, applique la même règle (EntityResolver en PHP).
class EntityResolver {
  const EntityResolver();

  EntityResolution resolve({
    required OperationKind operationKind,
    required EntityStatus entityStatus,
  }) {
    final bool isApplicable;
    switch (operationKind) {
      case OperationKind.create:
        // L’id d’une entité, généré par l’appareil, est neuf : une création
        // ne vise jamais une entité connue, même supprimée.
        isApplicable = entityStatus == EntityStatus.absent;
      case OperationKind.update:
      case OperationKind.delete:
        // Une suppression déjà reçue, ou concurrente d’une autre, ne change
        // rien à une entité déjà supprimée.
        isApplicable = entityStatus == EntityStatus.alive;
    }

    if (isApplicable) {
      return EntityResolution.apply;
    }

    return EntityResolution.keepCurrent;
  }
}
