import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/sync/exception/hlc_overflow_exception.dart';
import 'package:gollist/domain/sync/exception/invalid_hlc_exception.dart';
import 'package:gollist/domain/sync/factory/hlc_factory.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

import '../../../helpers/fixed_clock.dart';
import '../../../helpers/value_object/json_scenario.dart';
import '../../../helpers/shared_scenario_reader.dart';

/// Joue les scénarios partagés de shared/scenarios/sync/hlc/, dont le format
/// est décrit dans shared/scenarios/README.md. Le serveur joue les mêmes
/// fichiers : les deux HlcFactory doivent donner les mêmes HLC.
void main() {
  for (final JsonScenario scenario in SharedScenarioReader.readScenarios(
    'sync/hlc',
  )) {
    test(scenario.getString('description'), () {
      _playScenario(scenario);
    });
  }
}

void _playScenario(JsonScenario scenario) {
  final Map<String, String> deviceIds = <String, String>{};
  final Map<String, Hlc?> lastHlcs = <String, Hlc?>{};
  for (final MapEntry<String, JsonScenario> deviceEntry
      in scenario.getObjectsByName('devices').entries) {
    deviceIds[deviceEntry.key] = deviceEntry.value.getString('deviceId');
    final String? formattedLastHlc = deviceEntry.value.getNullableString(
      'lastHlc',
    );
    if (formattedLastHlc == null) {
      lastHlcs[deviceEntry.key] = null;
    } else {
      lastHlcs[deviceEntry.key] = Hlc.fromString(formattedLastHlc);
    }
  }

  for (final JsonScenario step in scenario.getObjectList('steps')) {
    final String deviceName = step.getString('device');
    final String? deviceId = deviceIds[deviceName];
    if (deviceId == null) {
      fail('${step.context} : appareil « $deviceName » inconnu.');
    }

    final FixedClock clock = FixedClock(DateTime.utc(2026));
    clock.setMilliseconds(step.getInt('clockMilliseconds'));
    final HlcFactory hlcFactory = HlcFactory(clock: clock, deviceId: deviceId);

    Hlc? obtainedHlc;
    String? obtainedError;
    try {
      obtainedHlc = _playAction(hlcFactory, lastHlcs[deviceName], step);
    } on HlcOverflowException {
      obtainedError = 'hlcOverflow';
    } on InvalidHlcException {
      obtainedError = 'invalidHlc';
    }

    if (step.has('expectedError')) {
      expect(
        obtainedError,
        step.getString('expectedError'),
        reason: step.context,
      );
      continue;
    }

    expect(obtainedError, isNull, reason: step.context);
    expect(
      obtainedHlc?.toString(),
      step.getString('expectedHlc'),
      reason: step.context,
    );
    lastHlcs[deviceName] = obtainedHlc;
  }
}

Hlc _playAction(HlcFactory hlcFactory, Hlc? lastHlc, JsonScenario step) {
  final String action = step.getString('action');
  switch (action) {
    case 'next':
      return hlcFactory.next(lastHlc: lastHlc);
    case 'receive':
      return hlcFactory.receive(
        lastHlc: lastHlc,
        remoteHlc: Hlc.fromString(step.getString('remoteHlc')),
      );
    default:
      fail('${step.context} : action « $action » inconnue.');
  }
}
