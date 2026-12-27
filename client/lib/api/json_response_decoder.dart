import 'dart:convert';

import 'package:http/http.dart' as http;

/// Lit le corps JSON d’une réponse de l’API.
class JsonResponseDecoder {
  const JsonResponseDecoder();

  /// Renvoie `null` si la réponse n’est pas du JSON.
  Object? decode(http.Response response) {
    try {
      // response.body lirait problem+json en latin-1 : aucun charset n’y est
      // annoncé.
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }
}
