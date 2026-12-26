/// Un genre d’opération qui n’existe pas dans le protocole (CLAUDE.md §7).
///
/// Pas de constructeur par défaut : l’exception se construit uniquement par
/// ses constructeurs nommés.
class UnknownOperationKindException implements Exception {
  UnknownOperationKindException.forValue(String operationKindValue)
    : message = 'Genre d’opération inconnu : « $operationKindValue ».';

  final String message;

  @override
  String toString() {
    return 'UnknownOperationKindException : $message';
  }
}
