/// Genre d’une opération, transporté par son champ kind et jamais déduit de
/// field ou de value (CLAUDE.md §7).
enum OperationKind {
  create('create'),
  update('update'),
  delete('delete');

  const OperationKind(this.value);

  /// Valeur du protocole, la même que OperationKind côté serveur.
  final String value;
}
