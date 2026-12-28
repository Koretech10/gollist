import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/api/sync/operation_subscriber_provider.dart';
import 'package:gollist/domain/shopping_list/value_object/category_title.dart';
import 'package:gollist/domain/shopping_list/value_object/item_line.dart';
import 'package:gollist/domain/shopping_list/value_object/shopping_list_title.dart';
import 'package:gollist/domain/sync/exception/unwritable_entity_exception.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/gollist_app.dart';
import 'package:gollist/repository/shopping_list/shopping_list_content_repository_provider.dart';
import 'package:gollist/repository/sync/operation_queue_repository_provider.dart';
import 'package:gollist/repository/user/session_repository_provider.dart';
import 'package:gollist/ui/shopping_list/check_item_command_handler_provider.dart';
import 'package:gollist/ui/shopping_list/create_shopping_list_command_handler_provider.dart';
import 'package:gollist/ui/sync/operation_receiver_provider.dart';
import 'package:gollist/ui/user/household_member_refresher_provider.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_household_member_refresher.dart';
import '../../helpers/fake_operation_receiver.dart';
import '../../helpers/fake_operation_subscriber.dart';
import '../../helpers/fake_shopping_list_content_repository.dart';
import '../../helpers/in_memory_operation_queue_repository.dart';
import '../../helpers/in_memory_session_repository.dart';
import '../../helpers/recording_check_item_command_handler.dart';
import '../../helpers/recording_create_shopping_list_command_handler.dart';

void main() {
  const String userId = '01JFZ9A0000000000000000001';
  const FakeShoppingListContentRepository filledList =
      FakeShoppingListContentRepository(
        shoppingListTitle: ShoppingListTitle(id: 'liste', name: 'Courses'),
        categoryTitles: <CategoryTitle>[
          CategoryTitle(id: 'sans', name: 'Sans catégorie', isDefault: true),
          CategoryTitle(id: 'frais', name: 'Frais', isDefault: false),
        ],
        itemLines: <ItemLine>[
          ItemLine(
            itemId: 'lait',
            categoryId: 'frais',
            label: '2 L lait',
            isChecked: false,
            checkerName: null,
          ),
          ItemLine(
            itemId: 'beurre',
            categoryId: 'frais',
            label: 'beurre',
            isChecked: true,
            checkerName: 'Marie Dupont',
          ),
          ItemLine(
            itemId: 'crème',
            categoryId: 'frais',
            label: 'crème',
            isChecked: true,
            checkerName: null,
          ),
        ],
      );

  late RecordingCheckItemCommandHandler checkHandler;
  late RecordingCreateShoppingListCommandHandler createHandler;

  setUp(() {
    checkHandler = RecordingCheckItemCommandHandler();
    createHandler = RecordingCreateShoppingListCommandHandler();
  });

  Future<void> pumpApp(
    WidgetTester tester,
    FakeShoppingListContentRepository contentRepository,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionRepositoryProvider.overrideWithValue(
            InMemorySessionRepository(
              Session(
                instanceUrl: Uri.parse('https://gollist.exemple.fr'),
                token: 'jeton',
                userId: userId,
                userName: 'Marie',
              ),
            ),
          ),
          operationSubscriberProvider.overrideWithValue(
            FakeOperationSubscriber(),
          ),
          householdMemberRefresherProvider.overrideWithValue(
            FakeHouseholdMemberRefresher(),
          ),
          operationReceiverProvider.overrideWithValue(FakeOperationReceiver()),
          operationQueueRepositoryProvider.overrideWithValue(
            InMemoryOperationQueueRepository(),
          ),
          shoppingListContentRepositoryProvider.overrideWithValue(
            contentRepository,
          ),
          checkItemCommandHandlerProvider.overrideWithValue(checkHandler),
          createShoppingListCommandHandlerProvider.overrideWithValue(
            createHandler,
          ),
        ],
        child: const GollistApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder findCheckboxOf(String label) {
    return find.descendant(
      of: find.ancestor(of: find.text(label), matching: find.byType(Row)),
      matching: find.byType(Checkbox),
    );
  }

  bool? isChecked(WidgetTester tester, String label) {
    return tester.widget<Checkbox>(findCheckboxOf(label)).value;
  }

  TextDecoration? getDecoration(WidgetTester tester, String label) {
    return tester.widget<Text>(find.text(label)).style?.decoration;
  }

  testWidgets('affiche les articles sous leur catégorie, les cochés à leur '
      'place', (WidgetTester tester) async {
    await pumpApp(tester, filledList);

    expect(find.widgetWithText(AppBar, 'Courses'), findsOneWidget);
    expect(find.text('Sans catégorie'), findsNothing);
    final List<double> lineTops = <double>[
      for (final String text in <String>[
        'Frais',
        '2 L lait',
        'beurre',
        'crème',
      ])
        tester.getTopLeft(find.text(text)).dy,
    ];
    expect(lineTops, List<double>.of(lineTops)..sort());
  });

  testWidgets('distingue un article coché, avec les initiales de son auteur', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, filledList);

    expect(isChecked(tester, '2 L lait'), isFalse);
    expect(
      getDecoration(tester, '2 L lait'),
      isNot(TextDecoration.lineThrough),
    );
    expect(isChecked(tester, 'beurre'), isTrue);
    expect(getDecoration(tester, 'beurre'), TextDecoration.lineThrough);
    expect(find.text('MD'), findsOneWidget);
    expect(find.byTooltip('Coché par Marie Dupont'), findsOneWidget);

    // Compte pas encore connu de l’appareil : coché, sans initiales.
    expect(getDecoration(tester, 'crème'), TextDecoration.lineThrough);
    expect(find.byType(CircleAvatar), findsOneWidget);
  });

  testWidgets('toucher la case coche ou décoche au nom de l’utilisateur', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, filledList);

    await tester.tap(findCheckboxOf('2 L lait'));
    await tester.tap(findCheckboxOf('beurre'));
    await tester.pump();

    expect(
      <Object>[
        for (final command in checkHandler.receivedCommands)
          (command.itemId, command.isChecked, command.authorId),
      ],
      <Object>[('lait', true, userId), ('beurre', false, userId)],
    );
  });

  testWidgets('cocher un article supprimé entre-temps ne signale rien', (
    WidgetTester tester,
  ) async {
    checkHandler.failure = UnwritableEntityException.forDeletedEntity(
      'Item',
      'lait',
    );
    await pumpApp(tester, filledList);

    await tester.tap(findCheckboxOf('2 L lait'));
    await tester.pump();

    expect(checkHandler.receivedCommands, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reste lisible et facile à toucher, en clair comme en sombre', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    for (final Brightness brightness in Brightness.values) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      await pumpApp(tester, filledList);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    semantics.dispose();
  });

  testWidgets('garde les initiales près du libellé sur un écran large', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester, filledList);

    final double left = tester.getTopLeft(findCheckboxOf('beurre')).dx;
    final double right = tester.getTopRight(find.byType(CircleAvatar)).dx;
    expect(right - left, lessThan(720));
    expect(left, greaterThan(600));
  });

  testWidgets('propose de créer une liste quand il n’y en a aucune, une seule '
      'fois pour un double appui', (WidgetTester tester) async {
    await pumpApp(tester, const FakeShoppingListContentRepository());

    await tester.tap(find.text('Créer une liste'));
    await tester.tap(find.text('Créer une liste'));
    await tester.pump();

    expect(createHandler.receivedCommands, hasLength(1));
    expect(createHandler.receivedCommands.single.name, 'Courses');
    expect(createHandler.receivedCommands.single.authorId, userId);
  });
}
