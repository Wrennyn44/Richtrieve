import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/feed/data/models/item_model.dart';
import 'package:my_app/features/feed/data/repositories/item_repository.dart';
import 'package:my_app/features/feed/presentation/state/feed_provider.dart';

void main() {
  test(
    'feed and pending providers react to shared item stream updates',
    () async {
      final repository = _StreamingItemRepository();
      final container = ProviderContainer(
        overrides: [itemRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(repository.close);
      addTearDown(container.dispose);

      final feedSubscription = container.listen(feedItemsProvider, (_, _) {});
      final pendingSubscription = container.listen(
        pendingItemsProvider,
        (_, _) {},
      );
      addTearDown(feedSubscription.close);
      addTearDown(pendingSubscription.close);

      final lostItem = _item('lost', ItemType.lost);
      final foundItem = _item('found', ItemType.found);
      repository.add([lostItem, foundItem]);
      await Future<void>.delayed(Duration.zero);

      expect(container.read(feedItemsProvider).requireValue, [
        lostItem,
        foundItem,
      ]);
      expect(container.read(pendingItemsProvider).requireValue, [
        lostItem,
        foundItem,
      ]);

      container.read(selectedFeedTypeProvider.notifier).state = ItemType.found;
      expect(container.read(feedItemsProvider).requireValue, [foundItem]);

      final updatedFoundItem = _item(
        'found-updated',
        ItemType.found,
        isResolved: true,
      );
      repository.add([lostItem, updatedFoundItem]);
      await Future<void>.delayed(Duration.zero);

      expect(container.read(feedItemsProvider).requireValue, [
        updatedFoundItem,
      ]);
      expect(container.read(pendingItemsProvider).requireValue, [lostItem]);
    },
  );
}

ItemModel _item(String id, ItemType type, {bool isResolved = false}) {
  return ItemModel(
    id: id,
    title: id,
    description: '',
    category: 'Other',
    type: type,
    locationName: 'Campus',
    latitude: 0,
    longitude: 0,
    reportedAt: DateTime(2026),
    userId: 'test-user',
    isResolved: isResolved,
  );
}

class _StreamingItemRepository implements ItemRepository {
  final StreamController<List<ItemModel>> _itemsController =
      StreamController<List<ItemModel>>.broadcast(sync: true);

  void add(List<ItemModel> items) => _itemsController.add(items);

  Future<void> close() => _itemsController.close();

  @override
  Stream<List<ItemModel>> watchItems({
    ItemType? type,
    String? category,
    String? query,
  }) => _itemsController.stream;

  @override
  Stream<List<ItemModel>> watchUserItems(String userId) =>
      _itemsController.stream;

  @override
  Future<List<ItemModel>> getItems({
    ItemType? type,
    String? category,
    String? query,
  }) async => [];

  @override
  Stream<ItemModel> watchItemById(String id) => const Stream.empty();

  @override
  Future<ItemModel> getItemById(String id) =>
      Future<ItemModel>.error(StateError('Item not found.'));
}
