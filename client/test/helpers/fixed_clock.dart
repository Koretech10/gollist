import 'package:gollist/domain/core/util/clock.dart';

/// Horloge des tests : renvoie l’heure qu’on lui donne, jusqu’à ce qu’on la
/// change.
class FixedClock implements Clock {
  FixedClock(DateTime currentTime) : _currentTime = currentTime.toUtc();

  DateTime _currentTime;

  void setTime(DateTime newTime) {
    _currentTime = newTime.toUtc();
  }

  void setMilliseconds(int millisecondsSinceEpoch) {
    _currentTime = DateTime.fromMillisecondsSinceEpoch(
      millisecondsSinceEpoch,
      isUtc: true,
    );
  }

  @override
  DateTime now() {
    return _currentTime;
  }
}
