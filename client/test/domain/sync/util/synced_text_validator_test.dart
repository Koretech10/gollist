import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/sync/exception/invalid_synced_text_exception.dart';
import 'package:gollist/domain/sync/util/synced_text_validator.dart';

void main() {
  const SyncedTextValidator textValidator = SyncedTextValidator();

  group('accepte', () {
    final Map<String, String> cases = <String, String>{
      'un texte court': 'pain',
      '255 caractères': 'a' * 255,
      '255 émojis, comptés chacun pour un caractère': '🥕' * 255,
    };

    cases.forEach((String description, String text) {
      test(description, () {
        expect(() => textValidator.validate(text), returnsNormally);
      });
    });
  });

  group('refuse', () {
    final Map<String, String> cases = <String, String>{
      'un texte vide': '',
      'un texte d’espaces': ' \t\n',
      '256 caractères': 'a' * 256,
      'un caractère nul': 'pa\u0000in',
    };

    cases.forEach((String description, String text) {
      test(description, () {
        expect(
          () => textValidator.validate(text),
          throwsA(isA<InvalidSyncedTextException>()),
        );
      });
    });
  });
}
