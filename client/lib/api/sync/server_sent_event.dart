/// Un message d’un flux SSE (Server-Sent Events).
class ServerSentEvent {
  const ServerSentEvent({required this.type, required this.data});

  /// `message` quand le serveur ne le précise pas.
  final String type;
  final String data;
}
