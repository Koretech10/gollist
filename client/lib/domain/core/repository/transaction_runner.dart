/// Exécute plusieurs écritures de la base locale dans une même transaction.
///
/// Le domaine ne connaît que cette interface : il ne dépend pas de drift
/// (docs/normes/client.md §3).
abstract interface class TransactionRunner {
  /// Valide les écritures des repositories appelés par [action] si elle se
  /// termine normalement ; si elle lève une exception, les annule toutes et
  /// relance l’exception.
  Future<void> run(Future<void> Function() action);
}
