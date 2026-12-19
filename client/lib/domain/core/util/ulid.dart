import 'dart:math';

import 'package:gollist/domain/core/util/clock.dart';

/// Génère les ULID : horodatage sur 48 bits, puis 80 bits aléatoires, en base 32
/// de Crockford.
///
/// Contrairement à `Ulid::generate()` de symfony/uid, le générateur ne garde
/// rien d’un appel à l’autre (docs/normes/client.md §3) : deux ULID de la même
/// milliseconde ne sont donc pas ordonnés entre eux. L’ordre des opérations
/// vient du HLC, pas de l’ULID.
class Ulid {
  Ulid({required this._clock, required this._random});

  static const String crockfordAlphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

  static const int maxTimestamp = 281474976710655;

  static const int _randomBlockCount = 4;

  static const int _maxRandomBlock = 0xFFFFF;

  final Clock _clock;
  final Random _random;

  String generate() {
    final int timestamp = _clock.now().millisecondsSinceEpoch;
    if (timestamp < 0 || timestamp > maxTimestamp) {
      throw StateError('L’horodatage $timestamp ne tient pas sur 48 bits.');
    }

    final StringBuffer ulid = StringBuffer();
    ulid.write(_encodeInBase32(timestamp, length: 10));
    for (int index = 0; index < _randomBlockCount; index++) {
      final int randomBlock = _random.nextInt(_maxRandomBlock + 1);
      ulid.write(_encodeInBase32(randomBlock, length: 4));
    }

    return ulid.toString();
  }

  String _encodeInBase32(int value, {required int length}) {
    final List<String> characters = List<String>.filled(length, '0');
    int remainingValue = value;
    for (int index = length - 1; index >= 0; index--) {
      characters[index] = crockfordAlphabet[remainingValue % 32];
      remainingValue = remainingValue ~/ 32;
    }

    return characters.join();
  }
}
