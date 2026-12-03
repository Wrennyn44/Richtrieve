import '../models/item_model.dart';

abstract class ItemRepository {
  Future<List<ItemModel>> getItems({
    ItemType? type,
    String? category,
    String? query,
  });
  Future<ItemModel> getItemById(String id);
}

class FakeItemRepository implements ItemRepository {
  final List<ItemModel> _items = [];

  @override
  Future<List<ItemModel>> getItems({
    ItemType? type,
    String? category,
    String? query,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    var results = _items;

    if (type != null) {
      results = results.where((item) => item.type == type).toList();
    }
    if (category != null && category != 'All') {
      results = results
          .where(
            (item) => item.category.toLowerCase() == category.toLowerCase(),
          )
          .toList();
    }
    if (query != null && query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      results = results
          .where(
            (item) =>
                item.title.toLowerCase().contains(q) ||
                item.description.toLowerCase().contains(q) ||
                item.category.toLowerCase().contains(q) ||
                item.locationName.toLowerCase().contains(q),
          )
          .toList();
    }
    return results;
  }

  @override
  Future<ItemModel> getItemById(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return _items.firstWhere((item) => item.id == id);
  }
}
