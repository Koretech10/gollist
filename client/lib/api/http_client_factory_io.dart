import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// Client HTTP d’Android.
class HttpClientFactory {
  const HttpClientFactory();

  /// Autorité de certification locale de Caddy, en PEM puis base64, donnée à
  /// la compilation par `make client-run`. Vide sinon.
  static const String _debugAuthority = String.fromEnvironment(
    'GOLLIST_DEBUG_AUTHORITY',
  );

  http.Client create() {
    // Jamais en release : seules les autorités du système y font foi.
    if (!kDebugMode || _debugAuthority.isEmpty) {
      return http.Client();
    }

    final SecurityContext securityContext = SecurityContext(
      withTrustedRoots: true,
    );
    securityContext.setTrustedCertificatesBytes(base64Decode(_debugAuthority));

    return IOClient(HttpClient(context: securityContext));
  }
}
