import 'package:gollist/domain/sync/exception/invalid_hlc_exception.dart';

/// Horodatage hybride d’une modification (HLC), au format du protocole :
/// `horodatage-compteur-appareil`, par exemple
/// `1734567890123-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3`.
///
/// La chaîne a toujours 45 caractères (CLAUDE.md §7) : l’ordre alphabétique
/// est donc l’ordre chronologique, et deux appareils ne produisent jamais le
/// même HLC.
class Hlc implements Comparable<Hlc> {
  /// Lève [InvalidHlcException] pour une valeur hors format.
  Hlc({
    required this.milliseconds,
    required this.counter,
    required this.deviceId,
  }) {
    if (milliseconds < 0 || milliseconds > maxMilliseconds) {
      throw InvalidHlcException.forMilliseconds(milliseconds);
    }
    if (counter < 0 || counter > maxCounter) {
      throw InvalidHlcException.forCounter(counter);
    }
    if (!_deviceIdPattern.hasMatch(deviceId)) {
      throw InvalidHlcException.forDeviceId(deviceId);
    }
  }

  /// Lève [InvalidHlcException] pour une chaîne mal formée.
  factory Hlc.fromString(String formattedHlc) {
    final RegExpMatch? match = _formatPattern.firstMatch(formattedHlc);
    if (match == null) {
      throw InvalidHlcException.forFormattedHlc(formattedHlc);
    }

    // Si l’expression correspond, ses trois groupes sont forcément remplis.
    return Hlc(
      milliseconds: int.parse(match.group(1)!),
      counter: int.parse(match.group(2)!),
      deviceId: match.group(3)!,
    );
  }

  static const int maxMilliseconds = 9999999999999;
  static const int maxCounter = 9999;

  // Un ULID commence par un horodatage de 48 bits écrit sur 50 bits : son
  // premier caractère ne dépasse donc pas 7.
  static final RegExp _deviceIdPattern = RegExp(
    r'^[0-7][0-9A-HJKMNP-TV-Z]{25}$',
  );
  static final RegExp _formatPattern = RegExp(
    r'^(\d{13})-(\d{4})-([0-7][0-9A-HJKMNP-TV-Z]{25})$',
  );

  /// Millisecondes depuis le 1er janvier 1970, en UTC.
  final int milliseconds;

  /// Départage les modifications d’une même milliseconde.
  final int counter;

  /// ULID de l’appareil qui a produit cet horodatage.
  final String deviceId;

  @override
  String toString() {
    final String paddedMilliseconds = milliseconds.toString().padLeft(13, '0');
    final String paddedCounter = counter.toString().padLeft(4, '0');

    return '$paddedMilliseconds-$paddedCounter-$deviceId';
  }

  /// Compare par ordre alphabétique, comme le serveur et la base locale.
  @override
  int compareTo(Hlc other) {
    return toString().compareTo(other.toString());
  }

  /// Change le comportement de l'opérateur == pour comparer deux objets qui pourraient être des Hlc.
  @override
  bool operator ==(Object other) {
    return other is Hlc && other.toString() == toString();
  }

  /// Deux HLC égaux doivent avoir le même hashCode, pour qu’un Set ou une Map
  /// les range au même endroit : il se calcule sur la même chaîne que `==`.
  @override
  int get hashCode {
    return toString().hashCode;
  }
}
