import 'dart:math';

/// Générateur aléatoire des tests : renvoie, dans l’ordre, les valeurs qu’on
/// lui a données, pour atteindre des cas limites précis.
class ScriptedRandom implements Random {
  ScriptedRandom(List<int> values) : _remainingValues = List<int>.of(values);

  final List<int> _remainingValues;

  @override
  int nextInt(int max) {
    if (_remainingValues.isEmpty) {
      throw StateError('Plus aucune valeur prévue pour ce test.');
    }

    return _remainingValues.removeAt(0);
  }

  @override
  double nextDouble() {
    throw UnimplementedError();
  }

  @override
  bool nextBool() {
    throw UnimplementedError();
  }
}
