import 'package:flutter_test/flutter_test.dart';
import 'package:gollist/gollist_app.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('affiche l’écran d’accueil intitulé Gollist', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GollistApp());

    expect(find.widgetWithText(AppBar, 'Gollist'), findsOneWidget);
    expect(find.text('Vos listes de courses'), findsOneWidget);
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
      await tester.pumpWidget(const GollistApp());
      await tester.pumpAndSettle();

      final BuildContext homeContext = tester.element(
        find.text('Vos listes de courses'),
      );
      expect(Theme.of(homeContext).brightness, deviceBrightness);
    }

    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });
}
