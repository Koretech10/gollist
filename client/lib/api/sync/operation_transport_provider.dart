import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/api/http_client_provider.dart';
import 'package:gollist/api/sync/http_operation_transport.dart';
import 'package:gollist/domain/sync/service/operation_transport.dart';

final Provider<OperationTransport> operationTransportProvider =
    Provider<OperationTransport>((Ref ref) {
      return HttpOperationTransport(ref.watch(httpClientProvider));
    });
