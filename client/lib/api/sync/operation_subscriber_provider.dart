import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/api/http_client_provider.dart';
import 'package:gollist/api/sync/mercure_operation_subscriber.dart';
import 'package:gollist/domain/sync/service/operation_subscriber.dart';

final Provider<OperationSubscriber> operationSubscriberProvider =
    Provider<OperationSubscriber>((Ref ref) {
      return MercureOperationSubscriber(ref.watch(httpClientProvider));
    });
