import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/api/sync/operation_subscriber_provider.dart';
import 'package:gollist/api/http_client_provider.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/gollist_app.dart';
import 'package:gollist/repository/sync/local_instance_repository_provider.dart';
import 'package:gollist/repository/sync/operation_queue_repository_provider.dart';
import 'package:gollist/repository/shopping_list/shopping_list_content_repository_provider.dart';
import 'package:gollist/repository/user/session_repository_provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:gollist/ui/sync/operation_receiver_provider.dart';
import 'package:gollist/ui/user/household_member_refresher_provider.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_household_member_refresher.dart';
import '../../helpers/fake_operation_receiver.dart';
import '../../helpers/fake_shopping_list_content_repository.dart';
import '../../helpers/fake_operation_subscriber.dart';
import '../../helpers/in_memory_local_instance_repository.dart';
import '../../helpers/in_memory_operation_queue_repository.dart';
import '../../helpers/in_memory_session_repository.dart';

void main() {
  late InMemorySessionRepository sessionRepository;
  late InMemoryLocalInstanceRepository localInstanceRepository;
  late InMemoryOperationQueueRepository operationQueueRepository;
  late int requestCount;

  setUp(() {
    sessionRepository = InMemorySessionRepository();
    localInstanceRepository = InMemoryLocalInstanceRepository();
    operationQueueRepository = InMemoryOperationQueueRepository();
    requestCount = 0;
  });

  Future<void> pumpApp(WidgetTester tester, http.Response response) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          operationSubscriberProvider.overrideWithValue(
            FakeOperationSubscriber(),
          ),
          householdMemberRefresherProvider.overrideWithValue(
            FakeHouseholdMemberRefresher(),
          ),
          shoppingListContentRepositoryProvider.overrideWithValue(
            const FakeShoppingListContentRepository(),
          ),
          operationReceiverProvider.overrideWithValue(FakeOperationReceiver()),
          operationQueueRepositoryProvider.overrideWithValue(
            operationQueueRepository,
          ),
          localInstanceRepositoryProvider.overrideWithValue(
            localInstanceRepository,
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

  http.Response acceptLogIn() {
    return http.Response(
      jsonEncode(<String, Object>{
        'token': 'jeton',
        'user': <String, String>{'id': '01JFZ', 'name': 'Marie'},
      }),
      200,
    );
  }

  /// Une modification d’un autre compte, que rien n’enverra pendant le test.
  Future<void> queueUnsentOperation() async {
    const String authorId = '01JFZ9A0000000000000000001';
    await operationQueueRepository.add(
      Operation(
        id: '01JFZ9E0000000000000000001',
        actionId: '01JFZ9F0000000000000000001',
        authorId: authorId,
        kind: OperationKind.delete,
        entityType: 'Item',
        entityId: '01JFZ9B0000000000000000001',
        field: null,
        value: null,
        previousHlc: null,
        hlc: Hlc.fromString('1734567890123-0000-$authorId'),
      ),
    );
  }

  testWidgets('garde les données en se reconnectant à la même instance', (
    WidgetTester tester,
  ) async {
    localInstanceRepository.instanceUrl = Uri.parse(
      'https://gollist.exemple.fr',
    );
    await queueUnsentOperation();
    await pumpApp(tester, acceptLogIn());

    await submitForm(tester, 'Gollist.exemple.fr/listes');

    expect(localInstanceRepository.eraseCount, 0);
    expect(sessionRepository.storedSession?.token, 'jeton');
  });

  testWidgets('efface les données en changeant d’instance, sans rien demander '
      'si tout est envoyé', (WidgetTester tester) async {
    localInstanceRepository.instanceUrl = Uri.parse('https://ancienne.fr');
    await pumpApp(tester, acceptLogIn());

    await submitForm(tester, 'gollist.exemple.fr');

    expect(localInstanceRepository.eraseCount, 1);
    expect(
      localInstanceRepository.instanceUrl,
      Uri.parse('https://gollist.exemple.fr'),
    );
    expect(find.text('Aucune liste pour l’instant'), findsOneWidget);
  });

  testWidgets('n’efface rien si la nouvelle instance refuse la connexion', (
    WidgetTester tester,
  ) async {
    localInstanceRepository.instanceUrl = Uri.parse('https://ancienne.fr');
    await pumpApp(
      tester,
      http.Response('{"detail":"Mot de passe incorrect."}', 401),
    );

    await submitForm(tester, 'gollist.exemple.fr');

    expect(localInstanceRepository.eraseCount, 0);
    expect(find.text('Mot de passe incorrect.'), findsOneWidget);
  });

  testWidgets('demande avant de perdre des modifications jamais envoyées', (
    WidgetTester tester,
  ) async {
    localInstanceRepository.instanceUrl = Uri.parse('https://ancienne.fr');
    await queueUnsentOperation();
    await pumpApp(tester, acceptLogIn());

    await submitForm(tester, 'gollist.exemple.fr');
    expect(
      find.textContaining('1 modification n’a pas encore été envoyée'),
      findsOneWidget,
    );
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(requestCount, 0);
    expect(localInstanceRepository.eraseCount, 0);
    expect(sessionRepository.storedSession, isNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Se connecter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Effacer et se connecter'));
    await tester.pumpAndSettle();
    expect(localInstanceRepository.eraseCount, 1);
    expect(find.text('Aucune liste pour l’instant'), findsOneWidget);
  });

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

    expect(find.text('Aucune liste pour l’instant'), findsOneWidget);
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
