import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/sync/enum/entity_resolution.dart';
import 'package:gollist/domain/sync/enum/entity_status.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/util/entity_resolver.dart';

import '../../../helpers/value_object/entity_operation_case.dart';

void main() {
  final List<EntityOperationCase> entityOperationCases = <EntityOperationCase>[
    EntityOperationCase(
      description: 'création d’une entité inconnue',
      operationKind: OperationKind.create,
      entityStatus: EntityStatus.absent,
      expectedResolution: EntityResolution.apply,
    ),
    EntityOperationCase(
      description: 'création d’une entité existante',
      operationKind: OperationKind.create,
      entityStatus: EntityStatus.alive,
      expectedResolution: EntityResolution.keepCurrent,
    ),
    EntityOperationCase(
      description: 'création d’une entité supprimée',
      operationKind: OperationKind.create,
      entityStatus: EntityStatus.deleted,
      expectedResolution: EntityResolution.keepCurrent,
    ),
    EntityOperationCase(
      description: 'modification d’une entité inconnue',
      operationKind: OperationKind.update,
      entityStatus: EntityStatus.absent,
      expectedResolution: EntityResolution.keepCurrent,
    ),
    EntityOperationCase(
      description: 'modification d’une entité existante',
      operationKind: OperationKind.update,
      entityStatus: EntityStatus.alive,
      expectedResolution: EntityResolution.apply,
    ),
    EntityOperationCase(
      description: 'modification d’une entité supprimée',
      operationKind: OperationKind.update,
      entityStatus: EntityStatus.deleted,
      expectedResolution: EntityResolution.keepCurrent,
    ),
    EntityOperationCase(
      description: 'suppression d’une entité inconnue',
      operationKind: OperationKind.delete,
      entityStatus: EntityStatus.absent,
      expectedResolution: EntityResolution.keepCurrent,
    ),
    EntityOperationCase(
      description: 'suppression d’une entité existante',
      operationKind: OperationKind.delete,
      entityStatus: EntityStatus.alive,
      expectedResolution: EntityResolution.apply,
    ),
    EntityOperationCase(
      description: 'suppression d’une entité supprimée',
      operationKind: OperationKind.delete,
      entityStatus: EntityStatus.deleted,
      expectedResolution: EntityResolution.keepCurrent,
    ),
  ];

  for (final EntityOperationCase entityOperationCase in entityOperationCases) {
    test(entityOperationCase.description, () {
      const EntityResolver entityResolver = EntityResolver();

      final EntityResolution resolution = entityResolver.resolve(
        operationKind: entityOperationCase.operationKind,
        entityStatus: entityOperationCase.entityStatus,
      );

      expect(resolution, entityOperationCase.expectedResolution);
    });
  }
}
