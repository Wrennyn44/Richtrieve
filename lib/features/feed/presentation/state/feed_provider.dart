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

final feedItemsProvider = StreamProvider<List<ItemModel>>((ref) {
  final repository = ref.watch(itemRepositoryProvider);
  final type = ref.watch(selectedFeedTypeProvider);
  final category = ref.watch(selectedCategoryProvider);
  final query = ref.watch(feedSearchQueryProvider);

  return repository.watchItems(type: type, category: category, query: query);
});

final pendingItemsProvider = StreamProvider<List<ItemModel>>((ref) {
  final repository = ref.watch(itemRepositoryProvider);
  return repository.watchItems().map(
    (items) => items.where((item) => !item.isResolved).toList(),
  );
});
