/// État de la synchronisation de cet appareil, pour l’interface.
enum SyncStatus {
  active('active'),

  /// Le serveur n’accepte plus la session : rien ne part avant une nouvelle
  /// connexion.
  sessionRefused('session_refused'),

  /// Le serveur est plus récent que l’application : rien ne part ni n’arrive
  /// avant sa mise à jour.
  applicationOutdated('application_outdated');

  const SyncStatus(this.value);

  final String value;
}
