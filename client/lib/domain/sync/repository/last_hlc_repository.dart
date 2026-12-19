import 'package:gollist/domain/sync/value_object/hlc.dart';

/// Garde le dernier HLC de l’appareil : le plus grand qu’il a créé ou reçu.
///
/// HlcFactory ne garde rien d’un appel à l’autre ; ce dernier HLC doit donc
/// être enregistré en base, dans la même transaction que l’opération qu’il
/// horodate, pour survivre à un redémarrage (docs/normes/client.md §3).
abstract interface class LastHlcRepository {
  /// `null` tant que l’appareil n’a créé ni reçu aucun HLC.
  Future<Hlc?> findLastHlc();

  Future<void> saveLastHlc(Hlc lastHlc);
}
