/// Le journal du serveur ne permet plus de rattraper l’appareil : il faut
/// repartir d’un instantané (CLAUDE.md §7).
class FullResyncRequiredException implements Exception {
  FullResyncRequiredException.forLastKnownSequence(int lastKnownSequence)
    : message =
          'Le journal du serveur ne permet plus de rattraper l’appareil '
          'depuis l’opération n° $lastKnownSequence.';

  final String message;

  @override
  String toString() {
    return 'FullResyncRequiredException : $message';
  }
}
