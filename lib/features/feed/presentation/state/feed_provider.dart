import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/item_model.dart';
import '../../data/repositories/item_repository.dart';

final itemRepositoryProvider = Provider<ItemRepository>((ref) {
  if (Firebase.apps.isEmpty) {
    return FakeItemRepository();
  }
  return FirestoreItemRepository();
});

// Toggle between Lost and Found (null represents All)
final selectedFeedTypeProvider = StateProvider<ItemType?>((ref) => null);

// Horizontal Category Filter: All, Pets, Electronics, Keys, Wallets
final selectedCategoryProvider = StateProvider<String>((ref) => 'All');

// Search query
final feedSearchQueryProvider = StateProvider<String>((ref) => '');

/// Single shared Firestore stream so filter changes and tabs reuse one listener.
final allItemsStreamProvider = StreamProvider<List<ItemModel>>((ref) {
  final repository = ref.watch(itemRepositoryProvider);
  return repository.watchItems();
});

final feedItemsProvider = Provider<AsyncValue<List<ItemModel>>>((ref) {
  final type = ref.watch(selectedFeedTypeProvider);
  final category = ref.watch(selectedCategoryProvider);
  final query = ref.watch(feedSearchQueryProvider);

  return ref
      .watch(allItemsStreamProvider)
      .whenData(
        (items) =>
            filterItems(items, type: type, category: category, query: query),
      );
});

final pendingItemsProvider = Provider<AsyncValue<List<ItemModel>>>((ref) {
  return ref
      .watch(allItemsStreamProvider)
      .whenData((items) => items.where((item) => !item.isResolved).toList());
});
