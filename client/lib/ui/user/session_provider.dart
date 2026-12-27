import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/domain/user/value_object/session.dart';
import 'package:gollist/repository/user/session_repository_provider.dart';

/// Session ouverte sur l’appareil, `null` s’il faut se connecter. À invalider
/// (`ref.invalidate`) après toute écriture de la session.
final FutureProvider<Session?> sessionProvider = FutureProvider<Session?>((
  Ref ref,
) {
  return ref.watch(sessionRepositoryProvider).findSession();
});
