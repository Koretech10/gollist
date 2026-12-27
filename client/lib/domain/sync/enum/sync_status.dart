/// État de la synchronisation de cet appareil, pour l’interface.
enum SyncStatus {
  active('active'),

  /// Le serveur n’accepte plus la session : rien ne part avant une nouvelle
  /// connexion.
  sessionRefused('session_refused');

  const SyncStatus(this.value);

  final String value;
}
