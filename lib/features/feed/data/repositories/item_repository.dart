import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/item_model.dart';

abstract class ItemRepository {
  Stream<List<ItemModel>> watchItems({
    ItemType? type,
    String? category,
    String? query,
  });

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

class FirestoreItemRepository implements ItemRepository {
  final FirebaseFirestore _firestore;

  FirestoreItemRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _items =>
      _firestore.collection('items');

  @override
  Stream<List<ItemModel>> watchItems({
    ItemType? type,
    String? category,
    String? query,
  }) {
    return _items
        .where('approvalStatus', isEqualTo: 'approved')
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => _sortNewestFirst(
            filterItems(
              snapshot.docs.map(ItemModel.fromFirestore).toList(),
              type: type,
              category: category,
              query: query,
            ),
          ),
        );
  }

  @override
  Future<List<ItemModel>> getItems({
    ItemType? type,
    String? category,
    String? query,
  }) async {
    final snapshot = await _items
        .where('approvalStatus', isEqualTo: 'approved')
        .limit(100)
        .get();
    return _sortNewestFirst(
      filterItems(
        snapshot.docs.map(ItemModel.fromFirestore).toList(),
        type: type,
        category: category,
        query: query,
      ),
    );
  }

  @override
  Stream<ItemModel> watchItemById(String id) {
    return _items.doc(id).snapshots().map((doc) {
      if (!doc.exists) {
        throw StateError('Item not found.');
      }
      return ItemModel.fromFirestore(doc);
    });
  }

  @override
  Future<ItemModel> getItemById(String id) async {
    final doc = await _items.doc(id).get();
    if (!doc.exists) {
      throw StateError('Item not found.');
    }
    return ItemModel.fromFirestore(doc);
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
