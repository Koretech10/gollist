/// Ouvre une session sur une instance, avec les valeurs tapées.
class LogInCommand {
  const LogInCommand({
    required this.instanceAddress,
    required this.username,
    required this.password,
    this.discardsUnsentOperations = false,
  });

  final String instanceAddress;
  final String username;
  final String password;

  /// Vrai quand l’utilisateur accepte de perdre les modifications en attente
  /// pour changer d’instance.
  final bool discardsUnsentOperations;
}
