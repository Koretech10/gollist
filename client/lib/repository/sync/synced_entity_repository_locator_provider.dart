import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gollist/database/gollist_database.dart';
import 'package:gollist/database/gollist_database_provider.dart';
import 'package:gollist/domain/sync/repository/synced_entity_repository.dart';
import 'package:gollist/domain/sync/service/synced_entity_repository_locator.dart';
import 'package:gollist/repository/shopping_list/drift_category_repository.dart';
import 'package:gollist/repository/shopping_list/drift_item_repository.dart';
import 'package:gollist/repository/shopping_list/drift_shopping_list_repository.dart';

/// Un type d’entité synchronisé en plus s’ajoute ici.
final Provider<SyncedEntityRepositoryLocator>
syncedEntityRepositoryLocatorProvider = Provider<SyncedEntityRepositoryLocator>(
  (Ref ref) {
    final GollistDatabase database = ref.watch(gollistDatabaseProvider);

    return SyncedEntityRepositoryLocator(<SyncedEntityRepository>[
      DriftShoppingListRepository(database),
      DriftCategoryRepository(database),
      DriftItemRepository(database),
    ]);
  },
);
