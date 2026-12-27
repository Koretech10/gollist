import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/shopping_list/util/initials_extractor.dart';

void main() {
  test('prend l’initiale du premier et du dernier mot', () {
    const Map<String, String> expectedInitials = <String, String>{
      'Marie': 'M',
      'élodie': 'É',
      'Marie Dupont': 'MD',
      'Jean-Paul Le Goff': 'JG',
      ' Marie  Dupont ': 'MD',
      '🦊 renard': '🦊R',
      ' - ': '',
      '': '',
    };

    for (final MapEntry<String, String> nameCase in expectedInitials.entries) {
      expect(
        const InitialsExtractor().extract(nameCase.key),
        nameCase.value,
        reason: nameCase.key,
      );
    }
  });
}
