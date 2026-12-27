/// Changer d’instance effacerait des modifications qui n’existent que sur cet
/// appareil : l’utilisateur doit d’abord l’accepter.
class UnsentOperationsException implements Exception {
  UnsentOperationsException.forActionCount(this.actionCount)
    : message =
          '$actionCount modification(s) en attente seraient perdues en '
          'changeant d’instance.';

  final int actionCount;
  final String message;

  @override
  String toString() {
    return 'UnsentOperationsException : $message';
  }
}
