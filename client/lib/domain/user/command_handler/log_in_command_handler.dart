import 'package:gollist/domain/sync/repository/local_instance_repository.dart';
import 'package:gollist/domain/sync/repository/operation_queue_repository.dart';
import 'package:gollist/domain/user/command/log_in_command.dart';
import 'package:gollist/domain/user/exception/unsent_operations_exception.dart';
import 'package:gollist/domain/user/repository/session_repository.dart';
import 'package:gollist/domain/user/service/authenticator.dart';
import 'package:gollist/domain/user/util/instance_address_parser.dart';
import 'package:gollist/domain/user/value_object/session.dart';

class LogInCommandHandler {
  LogInCommandHandler({
    required this._instanceAddressParser,
    required this._authenticator,
    required this._sessionRepository,
    required this._localInstanceRepository,
    required this._operationQueueRepository,
  });

  final InstanceAddressParser _instanceAddressParser;
  final Authenticator _authenticator;
  final SessionRepository _sessionRepository;
  final LocalInstanceRepository _localInstanceRepository;
  final OperationQueueRepository _operationQueueRepository;

  /// Se connecter à une autre instance efface toutes les données locales.
  ///
  /// Lève InvalidInstanceAddressException, UnsentOperationsException ou
  /// LogInFailedException, sans rien effacer ni enregistrer.
  Future<void> call(LogInCommand command) async {
    final Uri instanceUrl = _instanceAddressParser.parse(
      command.instanceAddress,
    );
    final bool changesInstance =
        await _localInstanceRepository.findInstanceUrl() != instanceUrl;
    if (changesInstance && !command.discardsUnsentOperations) {
      final int actionCount = await _operationQueueRepository.countActions();
      if (actionCount > 0) {
        throw UnsentOperationsException.forActionCount(actionCount);
      }
    }

    final Session session = await _authenticator.logIn(
      instanceUrl: instanceUrl,
      username: command.username.trim(),
      password: command.password,
    );

    // Avant la session : interrompu entre les deux, l’appareil garde une base
    // vide, jamais les données de l’ancienne instance sous la nouvelle.
    if (changesInstance) {
      await _localInstanceRepository.eraseForInstance(instanceUrl);
    }
    await _sessionRepository.saveSession(session);
  }
}
