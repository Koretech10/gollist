import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/api/http_client_factory.dart';
import 'package:http/http.dart' as http;

/// Client HTTP partagé par toute l’application, fermé avec elle.
final Provider<http.Client> httpClientProvider = Provider<http.Client>((
  Ref ref,
) {
  final http.Client httpClient = const HttpClientFactory().create();
  ref.onDispose(httpClient.close);
  return httpClient;
});
