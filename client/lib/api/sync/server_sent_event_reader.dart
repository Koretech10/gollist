import 'package:gollist/api/sync/server_sent_event.dart';

/// Reconstitue les messages d’un flux SSE à partir de ses lignes. Un message
/// occupe plusieurs lignes `champ: valeur` et se termine par une ligne vide.
///
/// Garde en mémoire le message en cours : il en faut un par flux.
class ServerSentEventReader {
  static const String _defaultType = 'message';

  String _type = _defaultType;
  final List<String> _dataLines = <String>[];

  /// Renvoie le message que cette ligne termine, ou une liste vide.
  List<ServerSentEvent> readLine(String line) {
    if (line.isEmpty) {
      return _finishEvent();
    }

    // Une ligne sans champ (« : ») est un signal de vie du hub.
    final int separatorIndex = line.indexOf(':');
    if (separatorIndex > 0) {
      final String fieldName = line.substring(0, separatorIndex);
      String fieldValue = line.substring(separatorIndex + 1);
      if (fieldValue.startsWith(' ')) {
        fieldValue = fieldValue.substring(1);
      }

      switch (fieldName) {
        case 'event':
          _type = fieldValue;
        case 'data':
          _dataLines.add(fieldValue);
      }
    }

    return const <ServerSentEvent>[];
  }

  List<ServerSentEvent> _finishEvent() {
    final List<ServerSentEvent> finishedEvents = <ServerSentEvent>[
      if (_dataLines.isNotEmpty)
        ServerSentEvent(type: _type, data: _dataLines.join('\n')),
    ];
    _type = _defaultType;
    _dataLines.clear();

    return finishedEvents;
  }
}
