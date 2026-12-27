/// Ouvre une session sur une instance, avec les valeurs tapées.
class LogInCommand {
  const LogInCommand({
    required this.instanceAddress,
    required this.username,
    required this.password,
  });

  final String instanceAddress;
  final String username;
  final String password;
}
