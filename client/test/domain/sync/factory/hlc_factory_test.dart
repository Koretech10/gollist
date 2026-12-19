import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/sync/exception/hlc_overflow_exception.dart';
import 'package:gollist/domain/sync/factory/hlc_factory.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

import '../../../helpers/fixed_clock.dart';

void main() {
  const String localDeviceId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
  const String remoteDeviceId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2B4';
  const int startMilliseconds = 1734567890123;

  late FixedClock clock;
  late HlcFactory hlcFactory;

  setUp(() {
    clock = FixedClock(DateTime.utc(2026));
    clock.setMilliseconds(startMilliseconds);
    hlcFactory = HlcFactory(clock: clock, deviceId: localDeviceId);
  });

  Hlc localHlc({required int milliseconds, required int counter}) {
    return Hlc(
      milliseconds: milliseconds,
      counter: counter,
      deviceId: localDeviceId,
    );
  }

  Hlc remoteHlc({required int milliseconds, required int counter}) {
    return Hlc(
      milliseconds: milliseconds,
      counter: counter,
      deviceId: remoteDeviceId,
    );
  }

  group('next', () {
    test('reprend l’heure de l’appareil, compteur à zéro, sans HLC '
        'précédent', () {
      final Hlc hlc = hlcFactory.next(lastHlc: null);

      expect(hlc.toString(), '$startMilliseconds-0000-$localDeviceId');
    });

    test('incrémente le compteur dans la même milliseconde', () {
      final Hlc hlc = hlcFactory.next(
        lastHlc: localHlc(milliseconds: startMilliseconds, counter: 1),
      );

      expect(hlc.milliseconds, startMilliseconds);
      expect(hlc.counter, 2);
    });

    test('remet le compteur à zéro quand l’heure avance', () {
      final Hlc hlc = hlcFactory.next(
        lastHlc: localHlc(milliseconds: startMilliseconds - 1, counter: 4),
      );

      expect(hlc.milliseconds, startMilliseconds);
      expect(hlc.counter, 0);
    });

    test('reste croissant quand l’horloge de l’appareil recule', () {
      final Hlc lastHlc = localHlc(
        milliseconds: startMilliseconds + 60000,
        counter: 0,
      );

      final Hlc hlc = hlcFactory.next(lastHlc: lastHlc);

      expect(hlc.milliseconds, startMilliseconds + 60000);
      expect(hlc.counter, 1);
      expect(hlc.compareTo(lastHlc), greaterThan(0));
    });

    test('porte l’identifiant de cet appareil, même après un HLC distant', () {
      final Hlc hlc = hlcFactory.next(
        lastHlc: remoteHlc(milliseconds: startMilliseconds, counter: 3),
      );

      expect(hlc.deviceId, localDeviceId);
      expect(hlc.counter, 4);
    });

    test('avance d’une milliseconde quand le compteur dépasse 9999', () {
      final Hlc lastHlc = localHlc(
        milliseconds: startMilliseconds,
        counter: 9999,
      );

      final Hlc hlc = hlcFactory.next(lastHlc: lastHlc);

      expect(hlc.milliseconds, startMilliseconds + 1);
      expect(hlc.counter, 0);
      expect(hlc.compareTo(lastHlc), greaterThan(0));
    });

    test('refuse un HLC au-delà de la dernière milliseconde', () {
      expect(
        () => hlcFactory.next(
          lastHlc: localHlc(
            milliseconds: Hlc.maxMilliseconds,
            counter: Hlc.maxCounter,
          ),
        ),
        throwsA(isA<HlcOverflowException>()),
      );
    });
  });

  group('receive', () {
    test('rattrape un appareil dont l’horloge avance', () {
      final Hlc aheadHlc = remoteHlc(
        milliseconds: startMilliseconds + 3600000,
        counter: 5,
      );

      final Hlc lastHlc = hlcFactory.receive(
        lastHlc: localHlc(milliseconds: startMilliseconds, counter: 0),
        remoteHlc: aheadHlc,
      );

      expect(lastHlc.milliseconds, startMilliseconds + 3600000);
      expect(lastHlc.counter, 6);
      expect(
        hlcFactory.next(lastHlc: lastHlc).compareTo(aheadHlc),
        greaterThan(0),
      );
    });

    test('dépasse un HLC distant de la même milliseconde', () {
      final Hlc lastHlc = hlcFactory.receive(
        lastHlc: localHlc(milliseconds: startMilliseconds, counter: 1),
        remoteHlc: remoteHlc(milliseconds: startMilliseconds, counter: 8),
      );

      expect(lastHlc.milliseconds, startMilliseconds);
      expect(lastHlc.counter, 9);
    });

    test('garde son avance sur un appareil en retard', () {
      final Hlc lastHlc = hlcFactory.receive(
        lastHlc: localHlc(milliseconds: startMilliseconds, counter: 1),
        remoteHlc: remoteHlc(
          milliseconds: startMilliseconds - 60000,
          counter: 9,
        ),
      );

      expect(lastHlc.milliseconds, startMilliseconds);
      expect(lastHlc.counter, 2);
    });

    test('suit l’heure de l’appareil quand elle est la plus grande', () {
      final Hlc lastHlc = hlcFactory.receive(
        lastHlc: localHlc(milliseconds: startMilliseconds - 10, counter: 0),
        remoteHlc: remoteHlc(milliseconds: startMilliseconds - 5, counter: 3),
      );

      expect(lastHlc.milliseconds, startMilliseconds);
      expect(lastHlc.counter, 0);
    });

    test('accepte un appareil sans HLC précédent', () {
      final Hlc lastHlc = hlcFactory.receive(
        lastHlc: null,
        remoteHlc: remoteHlc(milliseconds: startMilliseconds, counter: 3),
      );

      expect(lastHlc.toString(), '$startMilliseconds-0004-$localDeviceId');
    });

    test('atteint le dernier HLC représentable', () {
      final Hlc lastHlc = hlcFactory.receive(
        lastHlc: null,
        remoteHlc: remoteHlc(
          milliseconds: Hlc.maxMilliseconds,
          counter: Hlc.maxCounter - 1,
        ),
      );

      expect(lastHlc.toString(), '9999999999999-9999-$localDeviceId');
    });

    test('refuse un HLC distant égal au dernier HLC représentable', () {
      expect(
        () => hlcFactory.receive(
          lastHlc: null,
          remoteHlc: remoteHlc(
            milliseconds: Hlc.maxMilliseconds,
            counter: Hlc.maxCounter,
          ),
        ),
        throwsA(isA<HlcOverflowException>()),
      );
    });
  });
}
