import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/domain/sync/exception/outdated_application_exception.dart';
import 'package:gollist/domain/sync/exception/subscription_failed_exception.dart';
import 'package:gollist/domain/sync/value_object/recorded_operation.dart';
import 'package:gollist/domain/user/exception/session_refused_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/ui/sync/operation_subscription_keeper.dart';

import '../../helpers/fake_operation_subscriber.dart';

/// testWidgets donne une horloge factice : aucun widget n’est affiché.
void main() {
  final Session session = Session(
    instanceUrl: Uri.parse('https://gollist.exemple.fr'),
    token: 'jeton',
    userId: '01JFZ9A0000000000000000001',
    userName: 'Marie',
  );

  late FakeOperationSubscriber subscriber;
  late OperationSubscriptionKeeper keeper;
  late List<String> events;

  setUp(() {
    events = <String>[];
    subscriber = FakeOperationSubscriber();
    keeper = OperationSubscriptionKeeper(
      session: session,
      operationSubscriber: subscriber,
      onSubscribed: () => events.add('abonné'),
      onPublished: (List<RecordedOperation> _) => events.add('publié'),
      onSessionRefused: () => events.add('session refusée'),
      onApplicationOutdated: () => events.add('application trop ancienne'),
    );
  });

  testWidgets('se réabonne après chaque coupure', (WidgetTester tester) async {
    subscriber.isReachable = true;
    keeper.open();
    await tester.pump();
    subscriber.publish(<RecordedOperation>[]);
    await tester.pump();

    // Par exemple à l’expiration du jeton d’abonnement.
    subscriber.cutConnection();
    await tester.pump();
    expect(subscriber.getSubscriptionCount(), 1);
    await tester.pump(OperationSubscriptionKeeper.renewalDelay);

    expect(subscriber.getSubscriptionCount(), 2);
    expect(events, <String>['abonné', 'publié', 'abonné']);
    keeper.close();
  });

  testWidgets('ferme une connexion en erreur avant d’en ouvrir une autre', (
    WidgetTester tester,
  ) async {
    subscriber.isReachable = true;
    keeper.open();
    await tester.pump();

    subscriber.failConnection(
      SubscriptionFailedException.forUnreadableMessage(session.instanceUrl),
    );
    await tester.pump();
    expect(subscriber.isConnected(), isFalse);

    await tester.pump(OperationSubscriptionKeeper.renewalDelay);
    expect(subscriber.isConnected(), isTrue);
    keeper.close();
  });

  testWidgets('réessaie tant que l’instance ne répond pas', (
    WidgetTester tester,
  ) async {
    subscriber.failure = SubscriptionFailedException.forStatusCode(502);
    keeper.open();
    await tester.pump();
    await tester.pump(OperationSubscriptionKeeper.retryDelay);
    expect(subscriber.getSubscriptionCount(), 2);
    expect(events, isEmpty);

    subscriber
      ..failure = null
      ..isReachable = true;
    await tester.pump(OperationSubscriptionKeeper.retryDelay);
    expect(events, <String>['abonné']);
    keeper.close();
  });

  testWidgets('une fois fermé, ne se réabonne plus et abandonne la tentative '
      'en cours', (WidgetTester tester) async {
    keeper.open();
    await tester.pump();
    keeper.close();
    subscriber.acceptLastSubscription();
    await tester.pump();
    expect(subscriber.isConnected(), isFalse);

    subscriber.isReachable = true;
    keeper.open();
    await tester.pump();
    keeper.close();
    await tester.pump(const Duration(minutes: 5));

    expect(subscriber.isConnected(), isFalse);
    expect(subscriber.getSubscriptionCount(), 2);
    expect(events, <String>['abonné']);
  });

  testWidgets('ne réessaie pas après un refus', (WidgetTester tester) async {
    subscriber.failure = SessionRefusedException.forInstance(
      session.instanceUrl,
    );
    keeper.open();
    await tester.pump(const Duration(minutes: 5));
    keeper.close();

    subscriber.failure = OutdatedApplicationException.forInstance(
      session.instanceUrl,
    );
    keeper.open();
    await tester.pump(const Duration(minutes: 5));

    expect(events, <String>['session refusée', 'application trop ancienne']);
    expect(subscriber.getSubscriptionCount(), 2);
  });
}
