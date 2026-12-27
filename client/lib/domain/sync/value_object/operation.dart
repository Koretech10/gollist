import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/exception/invalid_operation_exception.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

/// Une opération du protocole : la création d’une entité, la modification
/// d’un de ses champs ou sa suppression.
class Operation {
  const Operation({
    required this.id,
    required this.actionId,
    required this.authorId,
    required this.kind,
    required this.entityType,
    required this.entityId,
    required this.field,
    required this.value,
    required this.hlc,
    required this.previousHlc,
  });

  /// Lit le format du protocole.
  ///
  /// Lève [InvalidOperationException] pour une opération incomplète,
  /// UnknownOperationKindException ou InvalidHlcException pour un genre ou un
  /// HLC hors format.
  factory Operation.fromJson(Map<String, Object?> operationJson) {
    if (operationJson case {
      'id': final String id,
      'actionId': final String actionId,
      'author': final String authorId,
      'kind': final String kindValue,
      'entityType': final String entityType,
      'entityId': final String entityId,
      'field': final String? field,
      'value': final Object? value,
      'hlc': final String formattedHlc,
      'previousHlc': final String? formattedPreviousHlc,
    }) {
      final OperationKind kind = OperationKind.fromValue(kindValue);
      final bool hasExpectedContent;
      switch (kind) {
        case OperationKind.create:
          hasExpectedContent = value is Map<String, Object?>;
        case OperationKind.update:
          hasExpectedContent = field != null && value != null;
        case OperationKind.delete:
          hasExpectedContent = true;
      }

      if (hasExpectedContent) {
        Hlc? previousHlc;
        if (formattedPreviousHlc != null) {
          previousHlc = Hlc.fromString(formattedPreviousHlc);
        }

        return Operation(
          id: id,
          actionId: actionId,
          authorId: authorId,
          kind: kind,
          entityType: entityType,
          entityId: entityId,
          field: field,
          value: value,
          hlc: Hlc.fromString(formattedHlc),
          previousHlc: previousHlc,
        );
      }
    }

    throw InvalidOperationException.forOperationId(operationJson['id']);
  }

  final String id;

  /// Commun aux opérations d’une même action de l’utilisateur (F13).
  final String actionId;

  final String authorId;
  final OperationKind kind;
  final String entityType;
  final String entityId;

  /// Renseigné pour une modification seulement.
  final String? field;

  /// Nouvelle valeur du champ, ou entité complète pour une création
  /// (`Map<String, Object?>`), avec les noms du protocole. `null` pour une
  /// suppression.
  final Object? value;

  final Hlc hlc;

  /// HLC de la valeur remplacée, `null` pour une création.
  final Hlc? previousHlc;

  /// Heure du geste, en UTC, donnée par le HLC : une opération peut
  /// s’appliquer bien après.
  DateTime getPerformedAt() {
    return DateTime.fromMillisecondsSinceEpoch(hlc.milliseconds, isUtc: true);
  }

  /// Format du protocole. L’appareil se lit dans le HLC, qu’il a produit.
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'actionId': actionId,
      'deviceId': hlc.deviceId,
      'author': authorId,
      'kind': kind.value,
      'entityType': entityType,
      'entityId': entityId,
      'field': field,
      'value': value,
      'hlc': hlc.toString(),
      'previousHlc': previousHlc?.toString(),
    };
  }
}
