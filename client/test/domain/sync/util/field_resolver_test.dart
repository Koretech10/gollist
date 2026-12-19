import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/sync/enum/field_resolution.dart';
import 'package:gollist/domain/sync/util/field_resolver.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

const String _phoneId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
const String _laptopId = '01JFZ8Q3V2N6R4T7W9X0Y1Z2B4';

void main() {
  group('garde la modification la plus récente', () {
    final List<_HlcPairCase> hlcPairCases = <_HlcPairCase>[
      _HlcPairCase(
        description: 'milliseconde plus récente',
        currentHlc: '1734567890123-0005-$_laptopId',
        incomingHlc: '1734567890124-0000-$_phoneId',
        expectedResolution: FieldResolution.apply,
      ),
      _HlcPairCase(
        description: 'milliseconde plus ancienne',
        currentHlc: '1734567890124-0000-$_phoneId',
        incomingHlc: '1734567890123-0005-$_laptopId',
        expectedResolution: FieldResolution.keepCurrent,
      ),
      _HlcPairCase(
        description: 'même milliseconde, compteur plus grand',
        currentHlc: '1734567890123-0001-$_laptopId',
        incomingHlc: '1734567890123-0002-$_phoneId',
        expectedResolution: FieldResolution.apply,
      ),
      _HlcPairCase(
        description: 'même milliseconde, compteur plus petit',
        currentHlc: '1734567890123-0002-$_phoneId',
        incomingHlc: '1734567890123-0001-$_laptopId',
        expectedResolution: FieldResolution.keepCurrent,
      ),
      _HlcPairCase(
        description: 'même milliseconde et même compteur, appareil plus grand',
        currentHlc: '1734567890123-0000-$_phoneId',
        incomingHlc: '1734567890123-0000-$_laptopId',
        expectedResolution: FieldResolution.apply,
      ),
      _HlcPairCase(
        description: 'même milliseconde et même compteur, appareil plus petit',
        currentHlc: '1734567890123-0000-$_laptopId',
        incomingHlc: '1734567890123-0000-$_phoneId',
        expectedResolution: FieldResolution.keepCurrent,
      ),
      _HlcPairCase(
        description: 'même HLC, modification reçue deux fois',
        currentHlc: '1734567890123-0000-$_phoneId',
        incomingHlc: '1734567890123-0000-$_phoneId',
        expectedResolution: FieldResolution.keepCurrent,
      ),
    ];

    for (final _HlcPairCase hlcPairCase in hlcPairCases) {
      test(hlcPairCase.description, () {
        const FieldResolver fieldResolver = FieldResolver();

        final FieldResolution resolution = fieldResolver.resolve(
          currentHlc: Hlc.fromString(hlcPairCase.currentHlc),
          incomingHlc: Hlc.fromString(hlcPairCase.incomingHlc),
        );

        expect(resolution, hlcPairCase.expectedResolution);
      });
    }
  });
}

class _HlcPairCase {
  _HlcPairCase({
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
