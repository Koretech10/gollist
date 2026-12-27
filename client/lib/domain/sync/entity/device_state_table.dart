import 'package:drift/drift.dart';
import 'package:gollist/database/converter/hlc_converter.dart';

/// L’état de synchronisation propre à cet appareil, jamais envoyé tel quel
/// au serveur. La table n’a qu’une ligne, créée au premier lancement.
@DataClassName('DeviceState')
class DeviceStateTable extends Table {
  @override
  String get tableName => 'device_state';

  /// Toujours 1 : la clé primaire interdit ainsi une seconde ligne. La valeur
  /// vient du code, car SQLite ignore le DEFAULT d’une clé primaire entière.
  late final IntColumn id = integer().clientDefault(() => 1)();

  /// ULID de l’appareil, qui ne change plus une fois créé (CLAUDE.md §7).
  late final TextColumn deviceId = text()();

  /// Dernier HLC créé ou reçu, vide tant qu’il n’y en a aucun.
  late final TextColumn lastHlc = text().map(const HlcConverter()).nullable()();

  /// Numéro de séquence de la dernière opération du serveur appliquée à la
  /// base locale, 0 s’il n’y en a aucune.
  late final IntColumn lastServerSequence = integer().withDefault(
    const Constant<int>(0),
  )();

  /// Instance d’où viennent les données de la base, vide avant la première
  /// connexion. La session ne suffit pas à le savoir : elle peut être perdue
  /// sans que la base le soit.
  late final TextColumn instanceUrl = text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
