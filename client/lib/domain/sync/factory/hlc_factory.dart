import 'dart:math';

import 'package:gollist/domain/core/util/clock.dart';
import 'package:gollist/domain/sync/exception/hlc_overflow_exception.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

/// Crée les HLC de l’appareil, selon l’algorithme de l’horloge hybride.
///
/// Chaque HLC créé est strictement plus grand que le dernier HLC de
/// l’appareil, même si son horloge recule ou retarde sur celle d’un autre
/// appareil : c’est ce qui rend la règle « le plus récent gagne » résistante
/// aux horloges mal réglées.
///
/// La fabrique ne garde rien d’un appel à l’autre (docs/normes/client.md §3) :
/// l’appelant lui donne le dernier HLC de l’appareil, et enregistre celui
/// qu’elle renvoie. `null` signifie que l’appareil n’a encore aucun HLC.
class HlcFactory {
  /// Les paramètres s’appellent `clock:` et `deviceId:` à l’appel.
  HlcFactory({required this._clock, required this._deviceId});

  final Clock _clock;
  final String _deviceId;

  /// HLC d’une modification faite sur cet appareil.
  ///
  /// Lève [HlcOverflowException] au-delà de la dernière milliseconde
  /// représentable.
  Hlc next({required Hlc? lastHlc}) {
    final Hlc previousHlc = _orInitialHlc(lastHlc);
    final int physicalMilliseconds = _readPhysicalMilliseconds();

    int milliseconds = previousHlc.milliseconds;
    int counter = previousHlc.counter + 1;
    if (physicalMilliseconds > milliseconds) {
      milliseconds = physicalMilliseconds;
      counter = 0;
    }

    return _createHlc(milliseconds: milliseconds, counter: counter);
  }

  /// Nouveau dernier HLC de l’appareil après réception du HLC d’une
  /// modification faite sur un autre appareil, pour que les prochaines
  /// modifications locales soient plus récentes.
  ///
  /// Lève [HlcOverflowException] au-delà de la dernière milliseconde
  /// représentable.
  Hlc receive({required Hlc? lastHlc, required Hlc remoteHlc}) {
    final Hlc previousHlc = _orInitialHlc(lastHlc);
    final int physicalMilliseconds = _readPhysicalMilliseconds();
    final int localMilliseconds = previousHlc.milliseconds;
    final int remoteMilliseconds = remoteHlc.milliseconds;

    int milliseconds = physicalMilliseconds;
    if (localMilliseconds > milliseconds) {
      milliseconds = localMilliseconds;
    }
    if (remoteMilliseconds > milliseconds) {
      milliseconds = remoteMilliseconds;
    }

    int counter = 0;
    if (milliseconds == localMilliseconds &&
        milliseconds == remoteMilliseconds) {
      counter = max(previousHlc.counter, remoteHlc.counter) + 1;
    } else if (milliseconds == localMilliseconds) {
      counter = previousHlc.counter + 1;
    } else if (milliseconds == remoteMilliseconds) {
      counter = remoteHlc.counter + 1;
    }

    return _createHlc(milliseconds: milliseconds, counter: counter);
  }

  Hlc _orInitialHlc(Hlc? lastHlc) {
    if (lastHlc == null) {
      return Hlc(milliseconds: 0, counter: 0, deviceId: _deviceId);
    }

    return lastHlc;
  }

  int _readPhysicalMilliseconds() {
    return _clock.now().millisecondsSinceEpoch;
  }

  /// CLAUDE.md §7 : un compteur saturé fait avancer l’horodatage d’une
  /// milliseconde, plutôt que de lever une erreur, sauf au-delà de la
  /// dernière milliseconde représentable.
  Hlc _createHlc({required int milliseconds, required int counter}) {
    int finalMilliseconds = milliseconds;
    int finalCounter = counter;
    if (finalCounter > Hlc.maxCounter) {
      finalMilliseconds = finalMilliseconds + 1;
      finalCounter = 0;
    }
    if (finalMilliseconds > Hlc.maxMilliseconds) {
      throw HlcOverflowException.forMilliseconds(finalMilliseconds);
    }

    return Hlc(
      milliseconds: finalMilliseconds,
      counter: finalCounter,
      deviceId: _deviceId,
    );
  }
}
