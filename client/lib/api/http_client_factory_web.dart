import 'package:http/http.dart' as http;

/// Dans la PWA, le navigateur vérifie lui-même les certificats.
class HttpClientFactory {
  const HttpClientFactory();

  http.Client create() {
    return http.Client();
  }
}
