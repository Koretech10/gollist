import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/api/http_client_provider.dart';
import 'package:gollist/api/user/http_authenticator.dart';
import 'package:gollist/domain/user/service/authenticator.dart';

final Provider<Authenticator> authenticatorProvider = Provider<Authenticator>((
  Ref ref,
) {
  return HttpAuthenticator(ref.watch(httpClientProvider));
});
