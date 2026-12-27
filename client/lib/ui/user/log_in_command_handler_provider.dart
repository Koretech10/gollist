import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/api/user/authenticator_provider.dart';
import 'package:gollist/domain/user/command_handler/log_in_command_handler.dart';
import 'package:gollist/domain/user/util/instance_address_parser.dart';
import 'package:gollist/repository/sync/local_instance_repository_provider.dart';
import 'package:gollist/repository/sync/operation_queue_repository_provider.dart';
import 'package:gollist/repository/user/session_repository_provider.dart';

final Provider<LogInCommandHandler> logInCommandHandlerProvider =
    Provider<LogInCommandHandler>((Ref ref) {
      return LogInCommandHandler(
        instanceAddressParser: const InstanceAddressParser(),
        authenticator: ref.watch(authenticatorProvider),
        sessionRepository: ref.watch(sessionRepositoryProvider),
        localInstanceRepository: ref.watch(localInstanceRepositoryProvider),
        operationQueueRepository: ref.watch(operationQueueRepositoryProvider),
      );
    });
