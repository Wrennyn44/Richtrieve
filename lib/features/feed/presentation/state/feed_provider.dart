import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/state/auth_provider.dart';
import '../../data/models/item_model.dart';
import '../../data/repositories/item_repository.dart';

final itemRepositoryProvider = Provider<ItemRepository>((ref) {
  return SupabaseItemRepository(client: Supabase.instance.client);
});

// Toggle between Lost and Found (null represents All)
final selectedFeedTypeProvider = StateProvider<ItemType?>((ref) => null);

// Horizontal Category Filter: All, Pets, Electronics, Keys, Wallets
final selectedCategoryProvider = StateProvider<String>((ref) => 'All');

// Search query
final feedSearchQueryProvider = StateProvider<String>((ref) => '');

/// One shared Supabase stream lets filters and tabs reuse a single subscription.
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

final myItemsStreamProvider = StreamProvider<List<ItemModel>>((ref) {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null || userId.isEmpty) {
    return Stream.value(const []);
  }
  return ref.watch(itemRepositoryProvider).watchUserItems(userId);
});
