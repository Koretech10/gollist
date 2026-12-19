import 'package:gollist/domain/sync/enum/field_resolution.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

/// Résout une modification reçue d’un champ face à la valeur détenue : la
/// plus récente, au sens du HLC, gagne. Chaque champ se résout seul : deux
/// modifications de champs ou d’entités différents s’appliquent toutes les
/// deux. Le serveur, qui fait foi, applique la même règle (FieldResolver en
/// PHP).
class FieldResolver {
  const FieldResolver();

  /// [currentHlc] est l’horodatage de la valeur détenue, [incomingHlc] celui
  /// de la modification reçue.
  FieldResolution resolve({required Hlc currentHlc, required Hlc incomingHlc}) {
    // Un HLC égal est celui de la valeur détenue : la même modification,
    // reçue une deuxième fois, n’a rien à changer.
    if (incomingHlc.compareTo(currentHlc) > 0) {
      return FieldResolution.apply;
    }

    return FieldResolution.keepCurrent;
  }
}
