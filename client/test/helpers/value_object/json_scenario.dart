import 'dart:convert';
import 'dart:io';

/// Objet JSON d’un scénario partagé (shared/scenarios/), lu avec des types
/// vérifiés, comme JsonScenario côté serveur. Il garde sa position dans le
/// fichier (fichier, puis clés et numéros d’éléments), que citent ses
/// erreurs et les messages des tests.
class JsonScenario {
  JsonScenario._(this._properties, this.context);

  /// Lève [FormatException] si le fichier ne contient pas un objet JSON.
  factory JsonScenario.fromFile(File scenarioFile) {
    return JsonScenario.fromJson(
      scenarioFile.readAsStringSync(),
      scenarioFile.path,
    );
  }

  /// [context] désigne le fichier d’où vient le JSON, pour les messages.
  /// Lève [FormatException] si le texte n’est pas un objet JSON.
  factory JsonScenario.fromJson(String scenarioJson, String context) {
    return JsonScenario.fromDecodedValue(jsonDecode(scenarioJson), context);
  }

  /// Lève [FormatException] si la valeur n’est pas un objet JSON.
  factory JsonScenario.fromDecodedValue(Object? decodedValue, String context) {
    if (decodedValue is! Map<String, Object?>) {
      throw FormatException('$context : objet JSON attendu.');
    }

    return JsonScenario._(decodedValue, context);
  }

  final Map<String, Object?> _properties;

  /// Fichier et position de cet objet, pour les messages d’erreur.
  final String context;

  bool has(String key) {
    return _properties.containsKey(key);
  }

  String getString(String key) {
    final Object? propertyValue = _properties[key];
    if (propertyValue is! String) {
      throw FormatException('$context : chaîne attendue pour « $key ».');
    }

    return propertyValue;
  }

  /// La clé doit être présente ; sa valeur peut être `null`.
  String? getNullableString(String key) {
    if (!has(key)) {
      throw FormatException('$context : clé « $key » manquante.');
    }
    if (_properties[key] == null) {
      return null;
    }

    return getString(key);
  }

  int getInt(String key) {
    final Object? propertyValue = _properties[key];
    if (propertyValue is! int) {
      throw FormatException('$context : entier attendu pour « $key ».');
    }

    return propertyValue;
  }

  /// Une valeur JSON simple : texte, booléen, nombre ou `null`, comme la
  /// valeur d’un champ dans une opération. La clé doit être présente.
  Object? getNullableScalar(String key) {
    if (!has(key)) {
      throw FormatException('$context : clé « $key » manquante.');
    }
    final Object? propertyValue = _properties[key];
    if (propertyValue != null &&
        propertyValue is! String &&
        propertyValue is! num &&
        propertyValue is! bool) {
      throw FormatException(
        '$context : texte, booléen, nombre ou null attendu pour « $key ».',
      );
    }

    return propertyValue;
  }

  /// Un objet JSON, ou `null`. La clé doit être présente.
  JsonScenario? getNullableObject(String key) {
    if (!has(key)) {
      throw FormatException('$context : clé « $key » manquante.');
    }
    if (_properties[key] == null) {
      return null;
    }

    return JsonScenario.fromDecodedValue(_properties[key], '$context, $key');
  }

  /// Un objet JSON dont chaque valeur est simple (texte, booléen, nombre ou
  /// `null`), par exemple les champs d’une entité créée, rangés par nom.
  Map<String, Object?> getNullableScalarsByName(String key) {
    final JsonScenario decodedScalars = JsonScenario.fromDecodedValue(
      _properties[key],
      '$context, $key',
    );
    final Map<String, Object?> scalarsByName = <String, Object?>{};
    for (final String name in decodedScalars._properties.keys) {
      scalarsByName[name] = decodedScalars.getNullableScalar(name);
    }

    return scalarsByName;
  }

  /// Un objet JSON dont chaque valeur est un objet, par exemple les
  /// appareils d’un scénario, rangés par nom.
  Map<String, JsonScenario> getObjectsByName(String key) {
    final JsonScenario container = JsonScenario.fromDecodedValue(
      _properties[key],
      '$context, $key',
    );
    final Map<String, JsonScenario> objectsByName = <String, JsonScenario>{};
    for (final MapEntry<String, Object?> entry
        in container._properties.entries) {
      objectsByName[entry.key] = JsonScenario.fromDecodedValue(
        entry.value,
        '$context, $key.${entry.key}',
      );
    }

    return objectsByName;
  }

  /// Une liste JSON d’objets, par exemple les étapes d’un scénario.
  List<JsonScenario> getObjectList(String key) {
    final Object? decodedList = _properties[key];
    if (decodedList is! List<Object?>) {
      throw FormatException('$context : liste JSON attendue pour « $key ».');
    }

    final List<JsonScenario> objects = <JsonScenario>[];
    for (int index = 0; index < decodedList.length; index++) {
      objects.add(
        JsonScenario.fromDecodedValue(
          decodedList[index],
          '$context, $key n°${index + 1}',
        ),
      );
    }

    return objects;
  }
}
