import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/shopping_list/command_handler/create_shopping_list_command_handler.dart';
import 'package:gollist/domain/sync/util/synced_text_validator.dart';
import 'package:gollist/repository/core/transaction_runner_provider.dart';
import 'package:gollist/ui/core/ulid_provider.dart';
import 'package:gollist/ui/sync/local_writer_provider.dart';

final Provider<CreateShoppingListCommandHandler>
createShoppingListCommandHandlerProvider =
    Provider<CreateShoppingListCommandHandler>((Ref ref) {
      return CreateShoppingListCommandHandler(
        transactionRunner: ref.watch(transactionRunnerProvider),
        localWriter: ref.watch(localWriterProvider),
        textValidator: const SyncedTextValidator(),
        ulid: ref.watch(ulidProvider),
      );
    });
