/// Une opération reçue qui n’a pas le format du protocole.
class InvalidOperationException implements Exception {
  InvalidOperationException.forOperationId(Object? operationId)
    : message = 'L’opération « $operationId » n’a pas le format attendu.';

  final String message;

  @override
  String toString() {
    return 'InvalidOperationException : $message';
  }
}
