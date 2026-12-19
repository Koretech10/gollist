import 'package:gollist/domain/sync/repository/last_hlc_repository.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

/// Repository des tests : garde le dernier HLC en mémoire, sans base.
class InMemoryLastHlcRepository implements LastHlcRepository {
  Hlc? _lastHlc;

  @override
  Future<Hlc?> findLastHlc() async {
    return _lastHlc;
  }

  @override
  Future<void> saveLastHlc(Hlc lastHlc) async {
    _lastHlc = lastHlc;
  }
}
