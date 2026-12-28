import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/api/sync/operation_subscriber_provider.dart';
import 'package:gollist/api/http_client_provider.dart';
import 'package:gollist/api/sync/operation_transport_provider.dart';
import 'package:gollist/domain/sync/enum/operation_kind.dart';
import 'package:gollist/domain/sync/exception/catch_up_failed_exception.dart';
import 'package:gollist/domain/sync/exception/full_resync_required_exception.dart';
import 'package:gollist/domain/sync/exception/outdated_application_exception.dart';
import 'package:gollist/domain/sync/value_object/hlc.dart';
import 'package:gollist/domain/sync/value_object/operation.dart';
import 'package:gollist/domain/sync/value_object/recorded_operation.dart';
import 'package:gollist/domain/user/exception/household_members_unavailable_exception.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/gollist_app.dart';
import 'package:gollist/repository/sync/local_instance_repository_provider.dart';
import 'package:gollist/repository/sync/operation_queue_repository_provider.dart';
import 'package:gollist/repository/shopping_list/shopping_list_content_repository_provider.dart';
import 'package:gollist/repository/user/session_repository_provider.dart';
import 'package:gollist/ui/sync/operation_subscription_keeper.dart';
import 'package:gollist/ui/sync/sync_scheduler.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:gollist/ui/sync/operation_receiver_provider.dart';
import 'package:gollist/ui/user/household_member_refresher_provider.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_operation_server.dart';
import '../../helpers/fake_household_member_refresher.dart';
import '../../helpers/fake_operation_receiver.dart';
import '../../helpers/fake_shopping_list_content_repository.dart';
import '../../helpers/fake_operation_subscriber.dart';
import '../../helpers/in_memory_local_instance_repository.dart';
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
  late FakeOperationReceiver receiver;
  late FakeOperationSubscriber subscriber;
  late FakeHouseholdMemberRefresher memberRefresher;
  late InMemoryOperationQueueRepository queue;
  late InMemorySessionRepository sessionRepository;

  setUp(() {
    server = FakeOperationServer();
    receiver = FakeOperationReceiver();
    subscriber = FakeOperationSubscriber();
    memberRefresher = FakeHouseholdMemberRefresher();
    queue = InMemoryOperationQueueRepository();
    sessionRepository = InMemorySessionRepository(openSession);
  });

  Operation createOperation(int number) {
    return Operation(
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
    );
  }

  Future<void> queueOperation(int number) async {
    await queue.add(createOperation(number));
  }

  RecordedOperation createRecordedOperation(int serverSequence) {
    return RecordedOperation(
      operation: createOperation(serverSequence),
      serverSequence: serverSequence,
    );
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionRepositoryProvider.overrideWithValue(sessionRepository),
          localInstanceRepositoryProvider.overrideWithValue(
            InMemoryLocalInstanceRepository(openSession.instanceUrl),
          ),
          operationSubscriberProvider.overrideWithValue(subscriber),
          householdMemberRefresherProvider.overrideWithValue(memberRefresher),
          shoppingListContentRepositoryProvider.overrideWithValue(
            const FakeShoppingListContentRepository(),
          ),
          operationReceiverProvider.overrideWithValue(receiver),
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
    await tester.pump(SyncScheduler.retryDelay);
    expect(server.pushCount, 2);

    server.isReachable = true;
    await tester.pump(SyncScheduler.retryDelay);

    expect(server.recordedOperations, hasLength(1));
    // La file est vide : plus aucune tentative.
    await tester.pump(SyncScheduler.retryDelay * 2);
    expect(server.pushCount, 3);
  });

  testWidgets('se tait en arrière-plan et reprend au premier plan', (
    WidgetTester tester,
  ) async {
    server.isReachable = false;
    await queueOperation(1);
    await pumpApp(tester);

    sendToBackground(tester);
    await tester.pump(SyncScheduler.retryDelay * 4);
    expect(server.pushCount, 1);

    server.isReachable = true;
    bringToForeground(tester);
    await tester.pump();
    expect(server.recordedOperations, hasLength(1));
  });

  testWidgets('reçoit les opérations des autres à l’ouverture, au retour au '
      'premier plan et après un envoi', (WidgetTester tester) async {
    await pumpApp(tester);
    expect(receiver.catchUpCount, 1);

    sendToBackground(tester);
    bringToForeground(tester);
    await tester.pump();
    expect(receiver.catchUpCount, 2);

    await queueOperation(1);
    await tester.pump();
    expect(receiver.catchUpCount, 3);
    expect(server.recordedOperations, hasLength(1));
  });

  testWidgets('reçoit même quand l’envoi échoue', (WidgetTester tester) async {
    server.isReachable = false;
    await queueOperation(1);

    await pumpApp(tester);

    expect(server.pushCount, 1);
    expect(receiver.catchUpCount, 1);
    sendToBackground(tester);
  });

  testWidgets('réessaie un rattrapage qui a échoué', (
    WidgetTester tester,
  ) async {
    receiver.failure = CatchUpFailedException.forStatusCode(502);
    await pumpApp(tester);
    await tester.pump(SyncScheduler.retryDelay);
    expect(receiver.catchUpCount, 2);

    receiver.failure = null;
    await tester.pump(SyncScheduler.retryDelay);
    await tester.pump(SyncScheduler.retryDelay * 2);
    expect(receiver.catchUpCount, 3);
  });

  testWidgets('ne redemande pas en boucle un journal trop court, et envoie '
      'toujours', (WidgetTester tester) async {
    receiver.failure = FullResyncRequiredException.forLastKnownSequence(7);
    await queueOperation(1);

    await pumpApp(tester);
    final int catchUpCountAtOpening = receiver.catchUpCount;
    await tester.pump(SyncScheduler.retryDelay * 2);

    expect(receiver.catchUpCount, catchUpCountAtOpening);
    expect(server.recordedOperations, hasLength(1));
  });

  testWidgets('applique les lots publiés sans rattrapage, et comble un trou '
      'par un rattrapage', (WidgetTester tester) async {
    subscriber.isReachable = true;
    await pumpApp(tester);
    final int catchUpCountAtOpening = receiver.catchUpCount;

    subscriber.publish(<RecordedOperation>[createRecordedOperation(1)]);
    subscriber.publish(<RecordedOperation>[createRecordedOperation(2)]);
    await tester.pump();
    expect(receiver.publishedSequences, <int>[1, 2]);
    expect(receiver.catchUpCount, catchUpCountAtOpening);

    receiver.isMissingOperations = true;
    subscriber.publish(<RecordedOperation>[createRecordedOperation(4)]);
    await tester.pump();
    expect(receiver.catchUpCount, catchUpCountAtOpening + 1);
    sendToBackground(tester);
  });

  testWidgets('rattrape après chaque abonnement', (WidgetTester tester) async {
    subscriber.isReachable = true;
    await pumpApp(tester);
    final int catchUpCountAtOpening = receiver.catchUpCount;

    subscriber.cutConnection();
    await tester.pump();
    await tester.pump(OperationSubscriptionKeeper.renewalDelay);

    expect(receiver.catchUpCount, catchUpCountAtOpening + 1);
    sendToBackground(tester);
  });

  testWidgets('relit les membres du foyer à l’ouverture et à chaque '
      'abonnement, puis seulement pour un auteur inconnu', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    expect(memberRefresher.refreshCount, 1);

    subscriber.acceptLastSubscription();
    await tester.pump();
    expect(memberRefresher.refreshCount, 2);

    subscriber.publish(<RecordedOperation>[createRecordedOperation(1)]);
    await tester.pump();
    expect(memberRefresher.refreshCount, 2);
    expect(memberRefresher.unknownCheckerSearchCount, 1);
    sendToBackground(tester);
  });

  testWidgets('des membres du foyer indisponibles n’arrêtent rien, et sont '
      'redemandés à l’échange suivant', (WidgetTester tester) async {
    memberRefresher.failure =
        HouseholdMembersUnavailableException.forStatusCode(502);
    await pumpApp(tester);
    await tester.pump(SyncScheduler.retryDelay * 2);
    expect(memberRefresher.refreshCount, 1);

    memberRefresher.failure = null;
    await queueOperation(1);
    await tester.pump();
    expect(server.recordedOperations, hasLength(1));
    expect(memberRefresher.refreshCount, 2);
  });

  testWidgets('ferme l’abonnement en arrière-plan et le rouvre au premier '
      'plan', (WidgetTester tester) async {
    subscriber.isReachable = true;
    await pumpApp(tester);
    expect(subscriber.isConnected(), isTrue);

    sendToBackground(tester);
    await tester.pump(const Duration(minutes: 5));
    expect(subscriber.isConnected(), isFalse);

    bringToForeground(tester);
    await tester.pump();
    expect(subscriber.isConnected(), isTrue);
    expect(subscriber.getSubscriptionCount(), 2);
    sendToBackground(tester);
  });

  testWidgets('une session refusée ferme aussi l’abonnement', (
    WidgetTester tester,
  ) async {
    subscriber.isReachable = true;
    await pumpApp(tester);

    server.acceptsSession = false;
    await queueOperation(1);
    await tester.pumpAndSettle();
    expect(find.textContaining('Veuillez vous reconnecter'), findsOneWidget);
    expect(subscriber.isConnected(), isFalse);

    sendToBackground(tester);
    bringToForeground(tester);
    await tester.pump();
    expect(subscriber.getSubscriptionCount(), 1);
  });

  testWidgets('un abonnement refusé arrête aussi l’envoi', (
    WidgetTester tester,
  ) async {
    subscriber.failure = SessionRefusedException.forInstance(
      openSession.instanceUrl,
    );
    await pumpApp(tester);

    await queueOperation(1);
    await tester.pump();

    expect(find.textContaining('Veuillez vous reconnecter'), findsOneWidget);
    expect(server.pushCount, 0);
  });

  testWidgets('une application trop ancienne ne synchronise plus rien, et le '
      'dit', (WidgetTester tester) async {
    server.acceptsProtocolVersion = false;
    await queueOperation(1);
    await pumpApp(tester);

    expect(
      find.textContaining('Veuillez mettre à jour l’application'),
      findsOneWidget,
    );
    expect(find.text('Aucune liste pour l’instant'), findsOneWidget);

    // Ni nouvelle opération, ni retour au premier plan, ni délai n’y change
    // rien : la file attend la mise à jour.
    await queueOperation(2);
    sendToBackground(tester);
    bringToForeground(tester);
    await tester.pump(SyncScheduler.retryDelay * 2);
    expect(server.pushCount, 1);
    expect(receiver.catchUpCount, 0);
    expect(queue.queuedOperations, hasLength(2));

    await tester.tap(find.text('Masquer'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Veuillez mettre à jour l’application'),
      findsNothing,
    );
  });

  testWidgets('un contenu inconnu reçu du serveur arrête aussi l’envoi', (
    WidgetTester tester,
  ) async {
    receiver.failure = OutdatedApplicationException.forUnknownContent(
      'ListTemplate',
    );
    await pumpApp(tester);

    await queueOperation(1);
    await tester.pump();

    expect(server.pushCount, 0);
    expect(
      find.textContaining('Veuillez mettre à jour l’application'),
      findsOneWidget,
    );
  });

  testWidgets('un rattrapage refusé affiche aussi le bandeau', (
    WidgetTester tester,
  ) async {
    receiver.failure = SessionRefusedException.forInstance(
      openSession.instanceUrl,
    );

    await pumpApp(tester);

    expect(find.textContaining('Veuillez vous reconnecter'), findsOneWidget);
    await tester.pump(SyncScheduler.retryDelay * 2);
    expect(receiver.catchUpCount, 1);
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

    expect(find.text('Aucune liste pour l’instant'), findsOneWidget);
    expect(find.textContaining('Veuillez vous reconnecter'), findsOneWidget);
    // Aucune nouvelle tentative avec ce jeton.
    await tester.pump(SyncScheduler.retryDelay * 2);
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
    expect(find.text('Aucune liste pour l’instant'), findsOneWidget);
    expect(find.textContaining('Veuillez vous reconnecter'), findsNothing);
    expect(server.recordedOperations, hasLength(1));
    expect(queue.queuedOperations, isEmpty);
  });
}
