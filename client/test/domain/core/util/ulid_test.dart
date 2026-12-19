import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/core/util/ulid.dart';

import '../../../helpers/fixed_clock.dart';
import '../../../helpers/scripted_random.dart';

void main() {
  final RegExp ulidPattern = RegExp(r'^[0-9A-HJKMNP-TV-Z]{26}$');
  const int maxRandomBlock = 0xFFFFF;

  late FixedClock clock;

  setUp(() {
    clock = FixedClock(DateTime.utc(2026));
    clock.setMilliseconds(1734567890123);
  });

  Ulid createUlid({int seed = 42}) {
    return Ulid(clock: clock, random: Random(seed));
  }

  Ulid createScriptedUlid(List<int> randomValues) {
    return Ulid(clock: clock, random: ScriptedRandom(randomValues));
  }

  test('produit 26 caractères de l’alphabet de Crockford, en majuscules', () {
    final Ulid ulid = createUlid();

    for (int index = 0; index < 100; index++) {
      clock.setMilliseconds(1734567890123 + index);
      expect(ulid.generate(), matches(ulidPattern));
    }
  });

  group('encode l’horodatage dans les 10 premiers caractères', () {
    final Map<String, (int, String)> cases = <String, (int, String)>{
      'exemple de la spécification ULID': (1469918176385, '01ARYZ6S41'),
      'origine des temps': (0, '0000000000'),
      'plus grand horodatage sur 48 bits': (281474976710655, '7ZZZZZZZZZ'),
    };
    for (final MapEntry<String, (int, String)> testCase in cases.entries) {
      test(testCase.key, () {
        final (int milliseconds, String expectedPrefix) = testCase.value;
        clock.setMilliseconds(milliseconds);

        expect(createUlid().generate().substring(0, 10), expectedPrefix);
      });
    }
  });

  test('encode la partie aléatoire en 4 blocs de 20 bits', () {
    clock.setMilliseconds(0);
    final Ulid ulid = createScriptedUlid(<int>[0, 1, 32, maxRandomBlock]);

    expect(
      ulid.generate(),
      '0000000000'
      '0000'
      '0001'
      '0010'
      'ZZZZ',
    );
  });

  test('refuse un horodatage au-delà de 48 bits', () {
    clock.setMilliseconds(Ulid.maxTimestamp + 1);

    expect(() => createUlid().generate(), throwsStateError);
  });

  test('tire une nouvelle partie aléatoire à chaque appel, même dans la même '
      'milliseconde', () {
    final Ulid ulid = createScriptedUlid(<int>[5, 5, 5, 5, 1, 2, 3, 4]);

    final String firstUlid = ulid.generate();
    final String secondUlid = ulid.generate();

    expect(secondUlid.substring(0, 10), firstUlid.substring(0, 10));
    expect(
      secondUlid.substring(10),
      '0001'
      '0002'
      '0003'
      '0004',
    );
  });

  test('l’ordre alphabétique suit l’ordre des horodatages', () {
    final Ulid ulid = createUlid();
    final List<String> generatedUlids = <String>[];
    for (final int milliseconds in <int>[
      1,
      31,
      32,
      1023,
      1024,
      1734567890123,
    ]) {
      clock.setMilliseconds(milliseconds);
      generatedUlids.add(ulid.generate());
    }

    final List<String> sortedUlids = List<String>.of(generatedUlids);
    sortedUlids.sort();

    expect(sortedUlids, generatedUlids);
  });

  test('un même générateur aléatoire donne le même ULID', () {
    expect(createUlid(seed: 7).generate(), createUlid(seed: 7).generate());
  });
}
