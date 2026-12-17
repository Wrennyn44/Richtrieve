import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/item_model.dart';

abstract class ItemRepository {
  Stream<List<ItemModel>> watchItems({
    ItemType? type,
    String? category,
    String? query,
  });

  Stream<List<ItemModel>> watchUserItems(String userId);

  Future<List<ItemModel>> getItems({
    ItemType? type,
    String? category,
    String? query,
  });

  Stream<ItemModel> watchItemById(String id);

  Future<ItemModel> getItemById(String id);
}

List<ItemModel> filterItems(
  List<ItemModel> items, {
  ItemType? type,
  String? category,
  String? query,
}) {
  var results = items;

  if (type != null) {
    results = results.where((item) => item.type == type).toList();
  }
  if (category != null && category != 'All') {
    results = results
        .where((item) => item.category.toLowerCase() == category.toLowerCase())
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

class SupabaseItemRepository implements ItemRepository {
  SupabaseItemRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Stream<List<ItemModel>> watchItems({
    ItemType? type,
    String? category,
    String? query,
  }) {
    return _client
        .from('items')
        .stream(primaryKey: ['id'])
        .eq('approval_status', 'approved')
        .order('reported_at', ascending: false)
        .limit(100)
        .map(
          (rows) => _sortNewestFirst(
            filterItems(
              rows.map(ItemModel.fromJson).toList(),
              type: type,
              category: category,
              query: query,
            ),
          ),
        );
  }

  @override
  Stream<List<ItemModel>> watchUserItems(String userId) {
    return _client
        .from('items')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('reported_at', ascending: false)
        .limit(100)
        .map((rows) => _sortNewestFirst(rows.map(ItemModel.fromJson).toList()));
  }

  @override
  Future<List<ItemModel>> getItems({
    ItemType? type,
    String? category,
    String? query,
  }) async {
    final rows = await _client
        .from('items')
        .select()
        .eq('approval_status', 'approved')
        .order('reported_at', ascending: false)
        .limit(100);
    return _sortNewestFirst(
      filterItems(
        rows.map(ItemModel.fromJson).toList(),
        type: type,
        category: category,
        query: query,
      ),
    );
  }

  @override
  Stream<ItemModel> watchItemById(String id) {
    return _client.from('items').stream(primaryKey: ['id']).eq('id', id).map((
      rows,
    ) {
      if (rows.isEmpty) throw StateError('Item not found.');
      return ItemModel.fromJson(rows.first);
    });
  }

  @override
  Future<ItemModel> getItemById(String id) async {
    final row = await _client.from('items').select().eq('id', id).maybeSingle();
    if (row == null) throw StateError('Item not found.');
    return ItemModel.fromJson(row);
  }
}

List<ItemModel> _sortNewestFirst(List<ItemModel> items) {
  return [...items]..sort((a, b) => b.reportedAt.compareTo(a.reportedAt));
}

class FakeItemRepository implements ItemRepository {
  final List<ItemModel> _items = [];

  @override
  Stream<List<ItemModel>> watchItems({
    ItemType? type,
    String? category,
    String? query,
  }) async* {
    yield await getItems(type: type, category: category, query: query);
  }

  @override
  Stream<List<ItemModel>> watchUserItems(String userId) async* {
    yield _sortNewestFirst(
      _items.where((item) => item.userId == userId).toList(),
    );
  }

  @override
  Future<List<ItemModel>> getItems({
    ItemType? type,
    String? category,
    String? query,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return _sortNewestFirst(
      filterItems(
        _items.where((item) => item.approvalStatus == 'approved').toList(),
        type: type,
        category: category,
        query: query,
      ),
    );
  }

  @override
  Stream<ItemModel> watchItemById(String id) async* {
    yield await getItemById(id);
  }

  @override
  Future<ItemModel> getItemById(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return _items.firstWhere((item) => item.id == id);
  }
}
