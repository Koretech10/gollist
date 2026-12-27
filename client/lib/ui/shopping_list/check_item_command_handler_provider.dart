import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/shopping_list/command_handler/check_item_command_handler.dart';
import 'package:gollist/ui/sync/local_writer_provider.dart';

final Provider<CheckItemCommandHandler> checkItemCommandHandlerProvider =
    Provider<CheckItemCommandHandler>((Ref ref) {
      return CheckItemCommandHandler(ref.watch(localWriterProvider));
    });
