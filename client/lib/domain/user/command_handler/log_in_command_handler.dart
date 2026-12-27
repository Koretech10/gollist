import 'package:gollist/domain/user/command/log_in_command.dart';
import 'package:gollist/domain/user/repository/session_repository.dart';
import 'package:gollist/domain/user/service/authenticator.dart';
import 'package:gollist/domain/user/util/instance_address_parser.dart';
import 'package:gollist/domain/user/value_object/session.dart';

class LogInCommandHandler {
  LogInCommandHandler({
    required this._instanceAddressParser,
    required this._authenticator,
    required this._sessionRepository,
  });

  final InstanceAddressParser _instanceAddressParser;
  final Authenticator _authenticator;
  final SessionRepository _sessionRepository;

  /// Lève InvalidInstanceAddressException ou LogInFailedException, sans rien
  /// enregistrer.
  Future<void> call(LogInCommand command) async {
    final Session session = await _authenticator.logIn(
      instanceUrl: _instanceAddressParser.parse(command.instanceAddress),
      username: command.username.trim(),
      password: command.password,
    );

    await _sessionRepository.saveSession(session);
  }
}
