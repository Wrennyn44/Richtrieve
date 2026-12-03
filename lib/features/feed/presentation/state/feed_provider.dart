import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/item_model.dart';
import '../../data/repositories/item_repository.dart';

final itemRepositoryProvider = Provider<ItemRepository>((ref) {
  return FakeItemRepository();
});

// Toggle between Lost and Found (null represents All)
final selectedFeedTypeProvider = StateProvider<ItemType?>((ref) => null);

// Horizontal Category Filter: All, Pets, Electronics, Keys, Wallets
final selectedCategoryProvider = StateProvider<String>((ref) => 'All');

// Search query
final feedSearchQueryProvider = StateProvider<String>((ref) => '');

final feedItemsProvider = FutureProvider<List<ItemModel>>((ref) async {
  final repository = ref.watch(itemRepositoryProvider);
  final type = ref.watch(selectedFeedTypeProvider);
  final category = ref.watch(selectedCategoryProvider);
  final query = ref.watch(feedSearchQueryProvider);

  return repository.getItems(type: type, category: category, query: query);
});

final pendingItemsProvider = FutureProvider<List<ItemModel>>((ref) async {
  final repository = ref.watch(itemRepositoryProvider);
  final items = await repository.getItems();
  return items.where((item) => !item.isResolved).toList();
});
