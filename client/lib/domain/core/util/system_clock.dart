import 'package:gollist/domain/core/util/clock.dart';

/// Horloge réelle de l’appareil, utilisée hors des tests.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() {
    return DateTime.now().toUtc();
  }
}
