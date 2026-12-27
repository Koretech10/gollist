import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/repository/user/secure_session_repository.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues(<String, String>{}));

  test('ne trouve aucune session avant la première connexion', () async {
    final SecureSessionRepository sessionRepository = SecureSessionRepository(
      const FlutterSecureStorage(),
    );

    expect(await sessionRepository.findSession(), isNull);
  });

  test('relit la session enregistrée par un lancement précédent', () async {
    await SecureSessionRepository(const FlutterSecureStorage()).saveSession(
      Session(
        instanceUrl: Uri.parse('https://gollist.exemple.fr:8443'),
        token: 'jeton',
        userId: '01JFZ0000000000000000MAR1E',
        userName: 'Marie',
      ),
    );

    final Session? foundSession = await SecureSessionRepository(
      const FlutterSecureStorage(),
    ).findSession();

    expect(
      foundSession?.instanceUrl.toString(),
      'https://gollist.exemple.fr:8443',
    );
    expect(foundSession?.token, 'jeton');
    expect(foundSession?.userId, '01JFZ0000000000000000MAR1E');
    expect(foundSession?.userName, 'Marie');
  });
}
