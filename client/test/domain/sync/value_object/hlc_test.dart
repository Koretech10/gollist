import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/sync/exception/invalid_hlc_exception.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

void main() {
  const String deviceId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';

  test(
    's’écrit sur 45 caractères, horodatage et compteur complétés de zéros',
    () {
      final Hlc hlc = Hlc(milliseconds: 42, counter: 7, deviceId: deviceId);

      expect(hlc.toString(), '0000000000042-0007-$deviceId');
      expect(hlc.toString().length, 45);
    },
  );

  test('se relit à l’identique', () {
    const String formattedHlc = '1734567890123-0012-$deviceId';

    final Hlc hlc = Hlc.fromString(formattedHlc);

    expect(hlc.milliseconds, 1734567890123);
    expect(hlc.counter, 12);
    expect(hlc.deviceId, deviceId);
    expect(hlc.toString(), formattedHlc);
  });

  group('refuse une chaîne mal formée', () {
    final Map<String, String> cases = <String, String>{
      'chaîne vide': '',
      'horodatage trop court': '173456789012-0000-$deviceId',
      'compteur trop court': '1734567890123-000-$deviceId',
      'appareil en minuscules': '1734567890123-0000-${deviceId.toLowerCase()}',
      'appareil qui n’est pas un ULID': '1734567890123-0000-appareil',
      'appareil commençant au-delà de 7':
          '1734567890123-0000-81JFZ8Q3V2N6R4T7W9X0Y1Z2A3',
      'séparateur différent': '1734567890123_0000_$deviceId',
      'saut de ligne final': '1734567890123-0000-$deviceId\n',
    };
    for (final MapEntry<String, String> testCase in cases.entries) {
      test(testCase.key, () {
        expect(
          () => Hlc.fromString(testCase.value),
          throwsA(isA<InvalidHlcException>()),
        );
      });
    }
  });

  group('refuse des valeurs hors format', () {
    test('compteur au-delà de 9999', () {
      expect(
        () => Hlc(milliseconds: 0, counter: 10000, deviceId: deviceId),
        throwsA(isA<InvalidHlcException>()),
      );
    });

    test('horodatage négatif', () {
      expect(
        () => Hlc(milliseconds: -1, counter: 0, deviceId: deviceId),
        throwsA(isA<InvalidHlcException>()),
      );
    });

    test('horodatage au-delà de 13 chiffres', () {
      expect(
        () => Hlc(milliseconds: 10000000000000, counter: 0, deviceId: deviceId),
        throwsA(isA<InvalidHlcException>()),
      );
    });

    test('appareil qui n’est pas un ULID', () {
      expect(
        () => Hlc(milliseconds: 0, counter: 0, deviceId: 'appareil'),
        throwsA(isA<InvalidHlcException>()),
      );
    });

    test('appareil commençant au-delà de 7', () {
      expect(
        () => Hlc(
          milliseconds: 0,
          counter: 0,
          deviceId: 'Z1JFZ8Q3V2N6R4T7W9X0Y1Z2A3',
        ),
        throwsA(isA<InvalidHlcException>()),
      );
    });
  });

  test('accepte le plus grand ULID', () {
    final Hlc hlc = Hlc.fromString(
      '1734567890123-0000-7ZZZZZZZZZZZZZZZZZZZZZZZZZ',
    );

    expect(hlc.deviceId, '7ZZZZZZZZZZZZZZZZZZZZZZZZZ');
  });

  test('l’ordre alphabétique est l’ordre chronologique', () {
    final List<Hlc> chronologicalHlcs = <Hlc>[
      Hlc(milliseconds: 9, counter: 0, deviceId: deviceId),
      Hlc(milliseconds: 9, counter: 1, deviceId: deviceId),
      Hlc(milliseconds: 9, counter: 10, deviceId: deviceId),
      Hlc(milliseconds: 10, counter: 0, deviceId: deviceId),
      Hlc(milliseconds: 1734567890123, counter: 0, deviceId: deviceId),
    ];

    for (int index = 1; index < chronologicalHlcs.length; index++) {
      final Hlc earlierHlc = chronologicalHlcs[index - 1];
      final Hlc laterHlc = chronologicalHlcs[index];
      expect(
        earlierHlc.toString().compareTo(laterHlc.toString()),
        lessThan(0),
        reason: '$earlierHlc doit précéder $laterHlc',
      );
      expect(earlierHlc.compareTo(laterHlc), lessThan(0));
    }
  });

  test('deux appareils au même instant donnent deux HLC différents', () {
    final Hlc firstDeviceHlc = Hlc(
      milliseconds: 5,
      counter: 0,
      deviceId: '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3',
    );
    final Hlc secondDeviceHlc = Hlc(
      milliseconds: 5,
      counter: 0,
      deviceId: '01JFZ8Q3V2N6R4T7W9X0Y1Z2A4',
    );

    expect(firstDeviceHlc, isNot(secondDeviceHlc));
    expect(firstDeviceHlc.compareTo(secondDeviceHlc), lessThan(0));
  });
}
