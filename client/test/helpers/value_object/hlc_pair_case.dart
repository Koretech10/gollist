import 'package:gollist/domain/sync/enum/field_resolution.dart';

/// Cas de test du FieldResolver : deux HLC et la décision attendue.
class HlcPairCase {
  HlcPairCase({
    required this.description,
    required this.currentHlc,
    required this.incomingHlc,
    required this.expectedResolution,
  });

  final String description;

  /// Horodatage de la valeur détenue.
  final String currentHlc;

  /// Horodatage de la modification reçue.
  final String incomingHlc;

  final FieldResolution expectedResolution;
}
