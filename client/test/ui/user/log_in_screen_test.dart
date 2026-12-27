import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/api/http_client_provider.dart';
import 'package:gollist/gollist_app.dart';
import 'package:gollist/repository/sync/operation_queue_repository_provider.dart';
import 'package:gollist/repository/user/session_repository_provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:gollist/ui/sync/operation_receiver_provider.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_operation_receiver.dart';
import '../../helpers/in_memory_operation_queue_repository.dart';
import '../../helpers/in_memory_session_repository.dart';

void main() {
  late InMemorySessionRepository sessionRepository;
  late int requestCount;

  setUp(() {
    sessionRepository = InMemorySessionRepository();
    requestCount = 0;
  });

  Future<void> pumpApp(WidgetTester tester, http.Response response) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          operationReceiverProvider.overrideWithValue(FakeOperationReceiver()),
          operationQueueRepositoryProvider.overrideWithValue(
            InMemoryOperationQueueRepository(),
          ),
          sessionRepositoryProvider.overrideWithValue(sessionRepository),
          httpClientProvider.overrideWithValue(
            MockClient((http.Request _) async {
              requestCount++;
              return response;
            }),
          ),
        ],
        child: const GollistApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> submitForm(WidgetTester tester, String instanceAddress) async {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Adresse de l’instance'),
      instanceAddress,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Identifiant'),
      'marie',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mot de passe'),
      'mot de passe',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Se connecter'));
    await tester.pumpAndSettle();
  }

  testWidgets('ouvre la session et affiche l’accueil', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      http.Response(
        jsonEncode(<String, Object>{
          'token': 'jeton',
          'user': <String, String>{'id': '01JFZ', 'name': 'Marie'},
        }),
        200,
      ),
    );

    await submitForm(tester, 'gollist.exemple.fr');

    expect(find.text('Vos listes de courses'), findsOneWidget);
    expect(sessionRepository.storedSession?.token, 'jeton');
  });

  testWidgets('affiche le refus et laisse réessayer', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      http.Response(
        jsonEncode(<String, String>{
          'detail': 'Identifiant ou mot de passe incorrect.',
        }),
        401,
      ),
    );

    await submitForm(tester, 'gollist.exemple.fr');

    expect(find.text('Identifiant ou mot de passe incorrect.'), findsOneWidget);
    expect(sessionRepository.storedSession, isNull);
    final FilledButton logInButton = tester.widget(
      find.widgetWithText(FilledButton, 'Se connecter'),
    );
    expect(logInButton.enabled, isTrue);
  });

  testWidgets('n’envoie rien à une adresse sans HTTPS', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, http.Response('', 500));

    await submitForm(tester, 'http://gollist.exemple.fr');

    expect(find.text('L’adresse doit commencer par https://.'), findsOneWidget);
    expect(requestCount, 0);
  });

  testWidgets('n’envoie rien si un champ est vide', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, http.Response('', 500));

    await tester.tap(find.widgetWithText(FilledButton, 'Se connecter'));
    await tester.pumpAndSettle();

    expect(find.text('Ce champ est obligatoire.'), findsNWidgets(3));
    expect(requestCount, 0);
  });
}
