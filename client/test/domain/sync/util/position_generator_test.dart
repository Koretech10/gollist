import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/sync/exception/invalid_position_exception.dart';
import 'package:gollist/domain/sync/util/position_generator.dart';

import '../../../helpers/value_object/position_case.dart';

const PositionGenerator _positionGenerator = PositionGenerator();

/// Compare deux positions octet par octet, comme COLLATE "C" dans
/// PostgreSQL.
int _compareBytes(String firstPosition, String secondPosition) {
  final List<int> firstBytes = utf8.encode(firstPosition);
  final List<int> secondBytes = utf8.encode(secondPosition);
  final int commonLength = firstBytes.length < secondBytes.length
      ? firstBytes.length
      : secondBytes.length;
  for (int index = 0; index < commonLength; index++) {
    if (firstBytes[index] != secondBytes[index]) {
      return firstBytes[index] - secondBytes[index];
    }
  }

  return firstBytes.length - secondBytes.length;
}

/// Vérifie que [position] est bien formée et strictement entre ses voisines.
void _expectBetween({
  required String position,
  required String? previousPosition,
  required String? nextPosition,
}) {
  expect(position, matches(RegExp(r'^[0-9A-Za-z]*[1-9A-Za-z]$')));
  if (previousPosition != null) {
    expect(
      previousPosition.compareTo(position),
      lessThan(0),
      reason: '$previousPosition doit précéder $position',
    );
  }
  if (nextPosition != null) {
    expect(
      position.compareTo(nextPosition),
      lessThan(0),
      reason: '$position doit précéder $nextPosition',
    );
  }
}

void main() {
  group('génère une position entre ses voisines', () {
    final List<PositionCase> positionCases = <PositionCase>[
      PositionCase(
        description: 'premier élément',
        previousPosition: null,
        nextPosition: null,
        expectedPosition: 'V',
      ),
      PositionCase(
        description: 'en fin : le chiffre suivant',
        previousPosition: 'V',
        nextPosition: null,
        expectedPosition: 'W',
      ),
      PositionCase(
        description: 'en fin, après une position longue',
        previousPosition: 'V3',
        nextPosition: null,
        expectedPosition: 'W',
      ),
      PositionCase(
        description: 'en fin, après le dernier chiffre',
        previousPosition: 'z',
        nextPosition: null,
        expectedPosition: 'z1',
      ),
      PositionCase(
        description: 'en fin, après une suite de derniers chiffres',
        previousPosition: 'zz',
        nextPosition: null,
        expectedPosition: 'zz1',
      ),
      PositionCase(
        description: 'en tête : le chiffre précédent',
        previousPosition: null,
        nextPosition: 'V',
        expectedPosition: 'U',
      ),
      PositionCase(
        description: 'en tête, avant 1 suivi d’autres chiffres',
        previousPosition: null,
        nextPosition: '1V',
        expectedPosition: '1',
      ),
      PositionCase(
        description: 'en tête, avant 1 seul',
        previousPosition: null,
        nextPosition: '1',
        expectedPosition: '0z',
      ),
      PositionCase(
        description: 'en tête, avant une position commençant par 0',
        previousPosition: null,
        nextPosition: '01',
        expectedPosition: '00z',
      ),
      PositionCase(
        description: 'entre deux positions séparées d’un chiffre',
        previousPosition: 'V',
        nextPosition: 'X',
        expectedPosition: 'W',
      ),
      PositionCase(
        description: 'entre deux positions éloignées : le milieu',
        previousPosition: '1',
        nextPosition: 'z',
        expectedPosition: 'V',
      ),
      PositionCase(
        description: 'entre deux chiffres consécutifs',
        previousPosition: 'V',
        nextPosition: 'W',
        expectedPosition: 'VV',
      ),
      PositionCase(
        description: 'avant une position plus longue au chiffre suivant',
        previousPosition: 'V',
        nextPosition: 'Wz',
        expectedPosition: 'W',
      ),
      PositionCase(
        description: 'entre une position et son prolongement',
        previousPosition: 'V',
        nextPosition: 'V1',
        expectedPosition: 'V0V',
      ),
      PositionCase(
        description: 'entre deux positions de préfixe commun',
        previousPosition: 'V3',
        nextPosition: 'V7',
        expectedPosition: 'V5',
      ),
      PositionCase(
        description: 'entre 0z et 1',
        previousPosition: '0z',
        nextPosition: '1',
        expectedPosition: '0zV',
      ),
    ];

    for (final PositionCase positionCase in positionCases) {
      test(positionCase.description, () {
        final String position = _positionGenerator.generateBetween(
          previousPosition: positionCase.previousPosition,
          nextPosition: positionCase.nextPosition,
        );

        expect(position, positionCase.expectedPosition);
        _expectBetween(
          position: position,
          previousPosition: positionCase.previousPosition,
          nextPosition: positionCase.nextPosition,
        );
      });
    }
  });

  group('refuse une position hors format', () {
    final Map<String, String> invalidPositions = <String, String>{
      'chaîne vide': '',
      'caractère accentué': 'é',
      'tiret': 'V-W',
      'espace': 'V W',
      'zéro final': 'V0',
      'zéro seul': '0',
    };
    for (final MapEntry<String, String> invalidPosition
        in invalidPositions.entries) {
      test('${invalidPosition.key}, comme position précédente', () {
        expect(
          () => _positionGenerator.generateBetween(
            previousPosition: invalidPosition.value,
          ),
          throwsA(isA<InvalidPositionException>()),
        );
      });

      test('${invalidPosition.key}, comme position suivante', () {
        expect(
          () => _positionGenerator.generateBetween(
            nextPosition: invalidPosition.value,
          ),
          throwsA(isA<InvalidPositionException>()),
        );
      });
    }
  });

  group('refuse des voisines dans le mauvais ordre', () {
    test('positions égales', () {
      expect(
        () => _positionGenerator.generateBetween(
          previousPosition: 'V',
          nextPosition: 'V',
        ),
        throwsA(isA<InvalidPositionException>()),
      );
    });

    test('position précédente après la suivante', () {
      expect(
        () => _positionGenerator.generateBetween(
          previousPosition: 'W',
          nextPosition: 'V',
        ),
        throwsA(isA<InvalidPositionException>()),
      );
    });
  });

  group('génère plusieurs positions entre deux voisines', () {
    test('aucune position', () {
      final List<String> positions = _positionGenerator.generateManyBetween(
        previousPosition: 'V',
        nextPosition: 'W',
        count: 0,
      );

      expect(positions, isEmpty);
    });

    test('une seule position : celle de generateBetween', () {
      final List<String> positions = _positionGenerator.generateManyBetween(
        previousPosition: 'V',
        nextPosition: 'W',
        count: 1,
      );

      expect(positions, <String>['VV']);
    });

    test('ensemble vide : autour de la première position', () {
      final List<String> positions = _positionGenerator.generateManyBetween(
        count: 3,
      );

      expect(positions, <String>['U', 'V', 'W']);
    });

    test('1 000 positions croissantes et courtes', () {
      const String previousPosition = 'V';
      const String nextPosition = 'W';

      final List<String> positions = _positionGenerator.generateManyBetween(
        previousPosition: previousPosition,
        nextPosition: nextPosition,
        count: 1000,
      );

      expect(positions.length, 1000);
      String lowerPosition = previousPosition;
      for (final String position in positions) {
        _expectBetween(
          position: position,
          previousPosition: lowerPosition,
          nextPosition: nextPosition,
        );
        expect(position.length, lessThanOrEqualTo(5));
        lowerPosition = position;
      }
    });

    test('insère entre deux éléments à égalité en redistribuant la suite', () {
      // Trois éléments créés hors ligne à la même position « P », rangés
      // par leur id, entre deux voisins « K » et « T ». On insère un
      // élément entre le premier et le deuxième.
      const String previousPosition = 'K';
      const String nextPosition = 'T';
      final List<String> displayedOrder = <String>[
        'premier',
        'inséré',
        'deuxième',
        'troisième',
      ];

      final List<String> positions = _positionGenerator.generateManyBetween(
        previousPosition: previousPosition,
        nextPosition: nextPosition,
        count: displayedOrder.length,
      );

      final Map<String, String> positionByElement = <String, String>{};
      for (int index = 0; index < displayedOrder.length; index++) {
        positionByElement[displayedOrder[index]] = positions[index];
      }
      final List<String> sortedElements = List<String>.of(displayedOrder);
      sortedElements.sort((String firstElement, String secondElement) {
        // Chaque élément vient de recevoir sa position.
        return positionByElement[firstElement]!.compareTo(
          positionByElement[secondElement]!,
        );
      });
      expect(sortedElements, displayedOrder);
      expect(positions.first.compareTo(previousPosition), greaterThan(0));
      expect(positions.last.compareTo(nextPosition), lessThan(0));
    });

    test('refuse des voisines égales', () {
      expect(
        () => _positionGenerator.generateManyBetween(
          previousPosition: 'P',
          nextPosition: 'P',
          count: 2,
        ),
        throwsA(isA<InvalidPositionException>()),
      );
    });

    test('refuse des voisines dans le mauvais ordre', () {
      expect(
        () => _positionGenerator.generateManyBetween(
          previousPosition: 'W',
          nextPosition: 'V',
          count: 2,
        ),
        throwsA(isA<InvalidPositionException>()),
      );
    });

    test('refuse une position hors format', () {
      expect(
        () => _positionGenerator.generateManyBetween(
          previousPosition: 'V0',
          count: 2,
        ),
        throwsA(isA<InvalidPositionException>()),
      );
    });
  });

  group('1 000 insertions successives au même endroit', () {
    test('en fin : la position reste courte', () {
      final List<String> positions = <String>[];
      String? lastPosition;
      for (int index = 0; index < 1000; index++) {
        final String position = _positionGenerator.generateBetween(
          previousPosition: lastPosition,
        );
        _expectBetween(
          position: position,
          previousPosition: lastPosition,
          nextPosition: null,
        );
        positions.add(position);
        lastPosition = position;
      }

      expect(positions.last.length, lessThanOrEqualTo(20));
    });

    test('en tête : la position reste courte', () {
      String? firstPosition;
      for (int index = 0; index < 1000; index++) {
        final String position = _positionGenerator.generateBetween(
          nextPosition: firstPosition,
        );
        _expectBetween(
          position: position,
          previousPosition: null,
          nextPosition: firstPosition,
        );
        firstPosition = position;
      }

      expect(firstPosition!.length, lessThanOrEqualTo(20));
    });

    test('juste après le même élément', () {
      const String anchorPosition = 'V';
      String nextPosition = 'W';
      for (int index = 0; index < 1000; index++) {
        final String position = _positionGenerator.generateBetween(
          previousPosition: anchorPosition,
          nextPosition: nextPosition,
        );
        _expectBetween(
          position: position,
          previousPosition: anchorPosition,
          nextPosition: nextPosition,
        );
        nextPosition = position;
      }

      // Chaque insertion coupe l’intervalle en deux : un caractère en base 62
      // en absorbe un peu moins de six.
      expect(nextPosition.length, lessThanOrEqualTo(200));
    });
  });

  test('le tri de Dart est celui de COLLATE "C"', () {
    final List<String> positions = <String>[];
    String? lastPosition;
    String? firstPosition;
    for (int index = 0; index < 200; index++) {
      lastPosition = _positionGenerator.generateBetween(
        previousPosition: lastPosition,
      );
      firstPosition = _positionGenerator.generateBetween(
        nextPosition: firstPosition ?? lastPosition,
      );
      positions.add(lastPosition);
      positions.add(firstPosition);
    }

    final List<String> sortedByDart = List<String>.of(positions);
    sortedByDart.sort();
    final List<String> sortedByBytes = List<String>.of(positions);
    sortedByBytes.sort(_compareBytes);

    expect(sortedByDart, sortedByBytes);
  });

  test('l’alphabet suit l’ordre ASCII', () {
    const String digits = PositionGenerator.digits;
    for (int index = 1; index < digits.length; index++) {
      expect(digits.codeUnitAt(index - 1), lessThan(digits.codeUnitAt(index)));
    }
  });
}
