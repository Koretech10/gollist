import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/api/http_client_provider.dart';
import 'package:gollist/api/sync/operation_transport_provider.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/gollist_app.dart';
import 'package:gollist/repository/sync/operation_queue_repository_provider.dart';
import 'package:gollist/repository/user/session_repository_provider.dart';
import 'package:gollist/ui/sync/operation_queue_scheduler.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_operation_server.dart';
import '../../helpers/in_memory_operation_queue_repository.dart';
import '../../helpers/in_memory_session_repository.dart';

void main() {
  const String userId = '01JFZ9A0000000000000000001';
  final Session openSession = Session(
    instanceUrl: Uri.parse('https://gollist.exemple.fr'),
    token: 'ancien jeton',
    userId: userId,
    userName: 'Marie',
  );

  late FakeOperationServer server;
  late InMemoryOperationQueueRepository queue;
  late InMemorySessionRepository sessionRepository;

  setUp(() {
    server = FakeOperationServer();
    queue = InMemoryOperationQueueRepository();
    sessionRepository = InMemorySessionRepository(openSession);
  });

  Future<void> queueOperation(int number) async {
    await queue.add(
      Operation(
        id: '01JFZ9E000000000000000000$number',
        actionId: '01JFZ9F000000000000000000$number',
        authorId: userId,
        kind: OperationKind.update,
        entityType: 'Item',
        entityId: '01JFZ9B0000000000000000001',
        field: 'isChecked',
        value: true,
        hlc: Hlc.fromString('173456789012$number-0000-$userId'),
        previousHlc: Hlc.fromString('1734567890120-0000-$userId'),
      ),
    );
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionRepositoryProvider.overrideWithValue(sessionRepository),
          operationQueueRepositoryProvider.overrideWithValue(queue),
          operationTransportProvider.overrideWithValue(server),
          // La connexion seule passe par lui.
          httpClientProvider.overrideWithValue(
            MockClient(
              (http.Request _) async => http.Response(
                '{"token":"nouveau jeton",'
                '"user":{"id":"$userId","name":"Marie"}}',
                200,
              ),
            ),
          ),
        ],
        child: const GollistApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  void sendToBackground(WidgetTester tester) {
    for (final AppLifecycleState state in <AppLifecycleState>[
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  void bringToForeground(WidgetTester tester) {
    for (final AppLifecycleState state in <AppLifecycleState>[
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  testWidgets('envoie à l’ouverture la file du lancement précédent', (
    WidgetTester tester,
  ) async {
    await queueOperation(1);

    await pumpApp(tester);

    expect(server.recordedOperations, hasLength(1));
    expect(queue.queuedOperations, isEmpty);
  });

  testWidgets('envoie aussitôt une nouvelle opération', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    expect(server.pushCount, 0);

    await queueOperation(1);
    await tester.pump();

    expect(server.recordedOperations, hasLength(1));
  });

  testWidgets('réessaie jusqu’au retour du réseau', (
    WidgetTester tester,
  ) async {
    server.isReachable = false;
    await queueOperation(1);
    await pumpApp(tester);
    await tester.pump(OperationQueueScheduler.retryDelay);
    expect(server.pushCount, 2);

    server.isReachable = true;
    await tester.pump(OperationQueueScheduler.retryDelay);

    expect(server.recordedOperations, hasLength(1));
    // La file est vide : plus aucune tentative.
    await tester.pump(OperationQueueScheduler.retryDelay * 2);
    expect(server.pushCount, 3);
  });

  testWidgets('se tait en arrière-plan et reprend au premier plan', (
    WidgetTester tester,
  ) async {
    server.isReachable = false;
    await queueOperation(1);
    await pumpApp(tester);

    sendToBackground(tester);
    await tester.pump(OperationQueueScheduler.retryDelay * 4);
    expect(server.pushCount, 1);

    server.isReachable = true;
    bringToForeground(tester);
    await tester.pump();
    expect(server.recordedOperations, hasLength(1));
  });

  testWidgets('place le bandeau en bas sur mobile et en haut sur desktop, '
      'jusqu’à la reconnexion', (WidgetTester tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 812);
    server.acceptsSession = false;
    await queueOperation(1);
    await pumpApp(tester);
    await tester.pump(const Duration(minutes: 1));

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byType(MaterialBanner), findsNothing);

    // Renoncer à se reconnecter fait revenir le bandeau, absent de l’écran
    // de connexion.
    await tester.tap(find.text('Se reconnecter'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(MaterialBanner), findsOneWidget);
  });

  testWidgets('le bandeau du bas suit le thème, même changé en cours '
      'd’affichage', (WidgetTester tester) async {
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 812);
    server.acceptsSession = false;
    await queueOperation(1);
    await pumpApp(tester);

    for (final Brightness brightness in Brightness.values) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      await tester.pumpAndSettle();

      final Material banner = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(SnackBar),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(
        ThemeData.estimateBrightnessForColor(
          banner.color ?? Colors.transparent,
        ),
        brightness,
      );
    }
  });

  testWidgets('une session refusée laisse l’accueil, puis la reconnexion '
      'envoie la file', (WidgetTester tester) async {
    server.acceptsSession = false;
    await queueOperation(1);
    await pumpApp(tester);

    expect(find.text('Vos listes de courses'), findsOneWidget);
    expect(find.textContaining('Veuillez vous reconnecter'), findsOneWidget);
    // Aucune nouvelle tentative avec ce jeton.
    await tester.pump(OperationQueueScheduler.retryDelay * 2);
    expect(server.pushCount, 1);

    server.acceptsSession = true;
    await tester.tap(find.text('Se reconnecter'));
    await tester.pumpAndSettle();
    expect(find.text('https://gollist.exemple.fr'), findsOneWidget);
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

    expect(sessionRepository.storedSession?.token, 'nouveau jeton');
    expect(find.text('Vos listes de courses'), findsOneWidget);
    expect(find.textContaining('Veuillez vous reconnecter'), findsNothing);
    expect(server.recordedOperations, hasLength(1));
    expect(queue.queuedOperations, isEmpty);
  });
}
