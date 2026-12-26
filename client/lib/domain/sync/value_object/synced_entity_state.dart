import 'package:gollist/domain/sync/exception/unknown_sync_field_exception.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

/// Ce que l’appareil détient d’une entité synchronisée : la valeur et le HLC
/// de chaque champ synchronisé, et sa suppression éventuelle.
class SyncedEntityState {
  const SyncedEntityState({
    required this.entityType,
    required this.fieldValues,
    required this.fieldHlcs,
    required this.deletedHlc,
  });

  final String entityType;

  /// Valeurs par champ, avec les noms du protocole.
  final Map<String, Object> fieldValues;

  /// HLC par champ, avec les mêmes clés que [fieldValues].
  final Map<String, Hlc> fieldHlcs;

  final Hlc? deletedHlc;

  bool isDeleted() {
    return deletedHlc != null;
  }

  /// Lève [UnknownSyncFieldException] pour un champ hors de la liste blanche.
  Object getFieldValue(String field) {
    final Object? fieldValue = fieldValues[field];
    if (fieldValue == null) {
      throw UnknownSyncFieldException.forEntityTypeAndField(entityType, field);
    }

    return fieldValue;
  }

  /// Lève [UnknownSyncFieldException] pour un champ hors de la liste blanche.
  Hlc getFieldHlc(String field) {
    final Hlc? fieldHlc = fieldHlcs[field];
    if (fieldHlc == null) {
      throw UnknownSyncFieldException.forEntityTypeAndField(entityType, field);
    }

    return fieldHlc;
  }

  /// Le plus récent HLC de l’entité, que porte une suppression en
  /// previousHlc (CLAUDE.md §7).
  Hlc getLatestHlc() {
    Hlc latestHlc = fieldHlcs.values.first;
    for (final Hlc fieldHlc in fieldHlcs.values) {
      if (fieldHlc.compareTo(latestHlc) > 0) {
        latestHlc = fieldHlc;
      }
    }

    return latestHlc;
  }
}
