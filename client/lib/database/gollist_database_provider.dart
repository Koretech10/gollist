import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/database/gollist_database.dart';

/// Base locale partagée par toute l'application, fermée avec elle.
///
/// Les tests la remplacent par une base en mémoire
/// (`gollistDatabaseProvider.overrideWithValue(…)`).
final Provider<GollistDatabase> gollistDatabaseProvider =
    Provider<GollistDatabase>((Ref ref) {
      final GollistDatabase database = GollistDatabase.onDevice();
      ref.onDispose(database.close);
      return database;
    });
