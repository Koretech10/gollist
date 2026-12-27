import 'package:gollist/domain/sync/util/protocol_version.dart';
import 'package:gollist/domain/user/value_object/session.dart';

/// En-têtes communs à toutes les requêtes de synchronisation.
class SyncHeadersFactory {
  const SyncHeadersFactory();

  static const String _protocolVersionHeader = 'Gollist-Protocol-Version';

  Map<String, String> create(Session session) {
    return <String, String>{
      'Accept': 'application/json',
      'Authorization': 'Bearer ${session.token}',
      _protocolVersionHeader: ProtocolVersion.current.toString(),
    };
  }
}
