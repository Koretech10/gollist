/// Source de l’heure courante, injectée dans tout le code de synchronisation
/// pour que les tests soient déterministes (docs/normes/commun.md §2).
///
/// Équivalent de `ClockInterface` de symfony/clock côté serveur.
abstract interface class Clock {
  /// Heure courante, toujours en UTC.
  DateTime now();
}
