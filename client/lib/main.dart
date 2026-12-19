import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/gollist_app.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // ProviderScope rend les providers (base locale, services) accessibles à
  // tous les écrans, comme le conteneur de services de Symfony.
  runApp(const ProviderScope(child: GollistApp()));
}
