import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/api/sync/operation_subscriber_provider.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/gollist_app.dart';
import 'package:gollist/repository/sync/operation_queue_repository_provider.dart';
import 'package:gollist/repository/shopping_list/shopping_list_content_repository_provider.dart';
import 'package:gollist/repository/user/session_repository_provider.dart';
import 'package:gollist/ui/sync/operation_receiver_provider.dart';
import 'package:gollist/ui/user/household_member_refresher_provider.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_household_member_refresher.dart';
import 'helpers/fake_operation_receiver.dart';
import 'helpers/fake_shopping_list_content_repository.dart';
import 'helpers/fake_operation_subscriber.dart';
import 'helpers/in_memory_operation_queue_repository.dart';
import 'helpers/in_memory_session_repository.dart';

void main() {
  final Session openSession = Session(
    instanceUrl: Uri.parse('https://gollist.exemple.fr'),
    token: 'jeton',
    userId: '01JFZ0000000000000000MAR1E',
    userName: 'Marie',
  );

  Widget createApp(Session? storedSession) {
    return ProviderScope(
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
          InMemoryOperationQueueRepository(),
        ),
        sessionRepositoryProvider.overrideWithValue(
          InMemorySessionRepository(storedSession),
        ),
      ],
      child: const GollistApp(),
    );
  }

  testWidgets('affiche la connexion sans session ouverte', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(createApp(null));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Connexion'), findsOneWidget);
  });

  testWidgets('affiche l’écran d’accueil quand une session est ouverte', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(createApp(openSession));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Gollist'), findsOneWidget);
    expect(find.text('Aucune liste pour l’instant'), findsOneWidget);
  });

  testWidgets('suit le thème clair ou sombre de l’appareil', (
    WidgetTester tester,
  ) async {
    final List<Brightness> deviceBrightnesses = <Brightness>[
      Brightness.light,
      Brightness.dark,
    ];

    for (final Brightness deviceBrightness in deviceBrightnesses) {
      tester.platformDispatcher.platformBrightnessTestValue = deviceBrightness;
      await tester.pumpWidget(createApp(openSession));
      await tester.pumpAndSettle();

      final BuildContext homeContext = tester.element(
        find.text('Aucune liste pour l’instant'),
      );
      expect(Theme.of(homeContext).brightness, deviceBrightness);
    }

    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });
}
