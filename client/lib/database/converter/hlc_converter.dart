import 'package:drift/drift.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';

/// Colonne qui stocke un Hlc sous sa forme de 45 caractères, comme HlcType
/// côté serveur : une ligne lue porte l’objet-valeur, jamais la chaîne, et
/// l’ordre de SQLite reste l’ordre chronologique.
class HlcConverter extends TypeConverter<Hlc, String> {
  const HlcConverter();

  @override
  Hlc fromSql(String fromDb) {
    return Hlc.fromString(fromDb);
  }

  @override
  String toSql(Hlc value) {
    return value.toString();
  }
}
