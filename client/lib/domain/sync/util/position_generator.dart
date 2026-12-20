import 'package:gollist/domain/sync/exception/invalid_position_exception.dart';

/// Génère les positions des listes, catégories et articles par indexation
/// fractionnaire (CLAUDE.md §7) : une position est une chaîne de chiffres en
/// base 62, lue comme la partie décimale d’un nombre entre 0 et 1 (« V »
/// vaut environ 0,5). Entre deux positions, il en existe toujours une
/// autre : un déplacement ne modifie que l’élément déplacé, sans renuméroter
/// ses voisins. Seule exception, des voisins à égalité, créés hors ligne sur
/// deux appareils, sont d’abord redistribués (generateManyBetween).
///
/// L’alphabet suit l’ordre ASCII (chiffres, majuscules, minuscules) : trier
/// les positions par String.compareTo() donne le même ordre que le serveur,
/// qui les trie en binaire (COLLATE "C" dans PostgreSQL). Seul le client
/// génère des positions ; le serveur les stocke sans les interpréter.
///
/// Une position ne finit jamais par 0 : « V0 » vaudrait « V », et il
/// n’existerait aucune position entre les deux.
class PositionGenerator {
  const PositionGenerator();

  static const String digits =
      '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';

  /// Position du premier élément d’un ensemble vide : le milieu de
  /// l’alphabet, pour laisser de la place avant comme après.
  static const String firstPosition = 'V';

  static final RegExp _positionPattern = RegExp(r'^[0-9A-Za-z]*[1-9A-Za-z]$');

  /// Renvoie une position entre [previousPosition] et [nextPosition] :
  /// en fin quand [nextPosition] est nul, en tête quand [previousPosition]
  /// est nul, [firstPosition] quand les deux le sont.
  ///
  /// Lève [InvalidPositionException] pour une position hors format, si
  /// [previousPosition] suit [nextPosition], ou si les deux sont égales :
  /// aucune position ne s’insère entre deux éléments à égalité, il faut
  /// d’abord les redistribuer avec [generateManyBetween].
  String generateBetween({String? previousPosition, String? nextPosition}) {
    _validateNeighbors(previousPosition, nextPosition);

    if (previousPosition == null && nextPosition == null) {
      return firstPosition;
    }
    if (nextPosition == null) {
      // Le cas où les deux sont nuls est traité plus haut.
      return _generateAfter(previousPosition!);
    }
    if (previousPosition == null) {
      return _generateBefore(nextPosition);
    }

    return _generateMidpoint(previousPosition, nextPosition);
  }

  /// Renvoie [count] positions distinctes et croissantes entre
  /// [previousPosition] et [nextPosition], avec les mêmes bornes que
  /// [generateBetween].
  ///
  /// Sert à redistribuer des éléments à égalité : deux appareils hors ligne
  /// peuvent donner la même position à deux éléments, que l’id départage
  /// (CLAUDE.md §7). Pour insérer un élément au milieu de cette suite, on
  /// redonne à toute la suite, élément inséré compris, des positions prises
  /// entre la position qui la précède et celle qui la suit, en gardant
  /// l’ordre affiché.
  ///
  /// Les positions sont prises par dichotomie : la plus longue ne compte
  /// qu’un caractère de plus tous les six doublements de [count] environ.
  List<String> generateManyBetween({
    String? previousPosition,
    String? nextPosition,
    required int count,
  }) {
    if (count < 0) {
      // Erreur de programmation de l’appelant, pas une donnée reçue.
      throw ArgumentError.value(count, 'count', 'doit être positif ou nul');
    }
    _validateNeighbors(previousPosition, nextPosition);

    final List<String> positions = <String>[];
    _addPositionsBetween(
      positions: positions,
      previousPosition: previousPosition,
      nextPosition: nextPosition,
      count: count,
    );

    return positions;
  }

  /// Ajoute à [positions], dans l’ordre, [count] positions entre deux
  /// bornes : celle du milieu, puis la moitié des autres de chaque côté.
  void _addPositionsBetween({
    required List<String> positions,
    required String? previousPosition,
    required String? nextPosition,
    required int count,
  }) {
    if (count == 0) {
      return;
    }

    final String middlePosition = generateBetween(
      previousPosition: previousPosition,
      nextPosition: nextPosition,
    );
    final int countBefore = (count - 1) ~/ 2;
    final int countAfter = count - 1 - countBefore;

    _addPositionsBetween(
      positions: positions,
      previousPosition: previousPosition,
      nextPosition: middlePosition,
      count: countBefore,
    );
    positions.add(middlePosition);
    _addPositionsBetween(
      positions: positions,
      previousPosition: middlePosition,
      nextPosition: nextPosition,
      count: countAfter,
    );
  }

  void _validateNeighbors(String? previousPosition, String? nextPosition) {
    if (previousPosition != null) {
      _validate(previousPosition);
    }
    if (nextPosition != null) {
      _validate(nextPosition);
    }
    if (previousPosition == null || nextPosition == null) {
      return;
    }

    final int order = previousPosition.compareTo(nextPosition);
    if (order == 0) {
      throw InvalidPositionException.forEqualPositions(previousPosition);
    }
    if (order > 0) {
      throw InvalidPositionException.forOrder(previousPosition, nextPosition);
    }
  }

  void _validate(String position) {
    if (!_positionPattern.hasMatch(position)) {
      throw InvalidPositionException.forPosition(position);
    }
  }

  /// Ajout en fin, le plus fréquent : on avance d’un seul chiffre
  /// (« V » → « W »), pour que la chaîne ne s’allonge que tous les 61 ajouts
  /// (« z » → « z1 »).
  String _generateAfter(String previousPosition) {
    final int firstDigit = digits.indexOf(previousPosition[0]);
    if (firstDigit < digits.length - 1) {
      return digits[firstDigit + 1];
    }

    final String rest = previousPosition.substring(1);
    if (rest.isEmpty) {
      return '${digits[firstDigit]}${digits[1]}';
    }

    return '${digits[firstDigit]}${_generateAfter(rest)}';
  }

  /// Ajout en tête : on recule d’un seul chiffre (« V » → « U »), comme
  /// pour un ajout en fin.
  String _generateBefore(String nextPosition) {
    final int firstDigit = digits.indexOf(nextPosition[0]);
    if (firstDigit > 1) {
      return digits[firstDigit - 1];
    }

    final String rest = nextPosition.substring(1);
    if (firstDigit == 1) {
      // « 1V » → « 1 » ; « 1 » → « 0z », puisque « 0 » seul est interdit.
      if (rest.isNotEmpty) {
        return digits[1];
      }

      return '${digits[0]}${digits[digits.length - 1]}';
    }

    // Le premier chiffre est 0 : la suite n’est pas vide, puisqu’une
    // position ne finit jamais par 0.
    return '${digits[0]}${_generateBefore(rest)}';
  }

  /// Insertion entre deux positions, où [lowerPosition] précède
  /// [upperPosition] ; [lowerPosition] peut être vide (0), [upperPosition]
  /// nul (1). On prend le milieu de l’intervalle : des insertions répétées
  /// au même endroit allongent la chaîne d’un caractère toutes les six
  /// environ, le moins possible.
  String _generateMidpoint(String lowerPosition, String? upperPosition) {
    if (upperPosition != null) {
      // Le préfixe commun est recopié tel quel. Une position plus courte se
      // lit complétée de 0 : « V » et « V01 » ont « V0 » en commun. Comme
      // lowerPosition précède upperPosition, ce préfixe s’arrête avant la
      // fin de upperPosition.
      int commonPrefixLength = 0;
      while (_digitAt(lowerPosition, commonPrefixLength) ==
          upperPosition[commonPrefixLength]) {
        commonPrefixLength++;
      }
      if (commonPrefixLength > 0) {
        final String commonPrefix = upperPosition.substring(
          0,
          commonPrefixLength,
        );
        final String lowerRest = _restAfter(lowerPosition, commonPrefixLength);
        final String upperRest = upperPosition.substring(commonPrefixLength);

        return '$commonPrefix${_generateMidpoint(lowerRest, upperRest)}';
      }
    }

    final int lowerDigit = digits.indexOf(_digitAt(lowerPosition, 0));
    final int upperDigit;
    if (upperPosition == null) {
      upperDigit = digits.length;
    } else {
      upperDigit = digits.indexOf(upperPosition[0]);
    }

    // Un chiffre au moins sépare les deux premiers : on prend celui du milieu.
    if (upperDigit - lowerDigit > 1) {
      return digits[(lowerDigit + upperDigit + 1) ~/ 2];
    }

    // Premiers chiffres consécutifs : si upperPosition a une suite, son
    // premier chiffre seul convient (« V » < « W » < « Wz »).
    if (upperPosition != null && upperPosition.length > 1) {
      return upperPosition[0];
    }

    // Sinon, on garde le premier chiffre de lowerPosition et on cherche,
    // sans borne supérieure, après la suite de lowerPosition.
    final String lowerRest = _restAfter(lowerPosition, 1);

    return '${digits[lowerDigit]}${_generateMidpoint(lowerRest, null)}';
  }

  /// Chiffre de [position] à l’indice [index], ou 0 au-delà de sa fin.
  String _digitAt(String position, int index) {
    if (index < position.length) {
      return position[index];
    }

    return digits[0];
  }

  /// Suite de [position] après ses [length] premiers chiffres, vide au-delà
  /// de sa fin.
  String _restAfter(String position, int length) {
    if (length < position.length) {
      return position.substring(length);
    }

    return '';
  }
}
