import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../feed/data/models/item_model.dart';
import '../models/admin_item_record.dart';
import '../services/admin_service.dart';
import '../widgets/admin_common.dart';

class AdminItemsScreen extends ConsumerStatefulWidget {
  const AdminItemsScreen({super.key});

  @override
  ConsumerState<AdminItemsScreen> createState() => _AdminItemsScreenState();
}

class _AdminItemsScreenState extends ConsumerState<AdminItemsScreen> {
  final _searchController = TextEditingController();
  String _typeFilter = 'All types';
  String _statusFilter = 'All status';
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(adminItemsProvider);
    return itemsAsync.when(
      loading: () => const AdminLoadState(isLoading: true),
      error: (error, _) => AdminLoadState(
        isLoading: false,
        error: error,
        onRetry: () => ref.invalidate(adminItemsProvider),
      ),
      data: (records) {
        final filtered = records.where(_matches).toList();
        return Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AdminPageHeader(
                title: 'Item management',
                subtitle: 'Review lost and found reports and update their resolution status.',
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AdminSearchField(
                    controller: _searchController,
                    hint: 'Search items, category or reporter',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  _filterDropdown(
                    value: _typeFilter,
                    values: const ['All types', 'Lost', 'Found'],
                    onChanged: (value) => setState(() => _typeFilter = value),
                  ),
                  _filterDropdown(
                    value: _statusFilter,
                    values: const ['All status', 'Open', 'Resolved'],
                    onChanged: (value) => setState(() => _statusFilter = value),
                  ),
                  Text('${filtered.length} items'),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: filtered.isEmpty
                    ? AdminLoadState(
                        isLoading: false,
                        emptyMessage: records.isEmpty
                            ? 'No item reports were found.'
                            : 'No items match these filters.',
                      )
                    : AdminPanelCard(
                        padding: EdgeInsets.zero,
                        child: SingleChildScrollView(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columns: const [
                                DataColumn(label: Text('ITEM')),
                                DataColumn(label: Text('TYPE')),
                                DataColumn(label: Text('REPORTER')),
                                DataColumn(label: Text('LOCATION')),
                                DataColumn(label: Text('REPORTED')),
                                DataColumn(label: Text('STATUS')),
                                DataColumn(label: Text('ACTIONS')),
                              ],
                              rows: filtered.map(_itemRow).toList(),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _filterDropdown({
    required String value,
    required List<String> values,
    required ValueChanged<String> onChanged,
  }) {
    return DropdownButton<String>(
      value: value,
      items: values
          .map((option) => DropdownMenuItem(value: option, child: Text(option)))
          .toList(),
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }

  bool _matches(AdminItemRecord record) {
    final item = record.item;
    if (_typeFilter != 'All types' &&
        _typeFilter.toLowerCase() != item.type.name) {
      return false;
    }
    if (_statusFilter == 'Open' && item.isResolved) return false;
    if (_statusFilter == 'Resolved' && !item.isResolved) return false;
    final query = _query.trim().toLowerCase();
    return query.isEmpty ||
        item.title.toLowerCase().contains(query) ||
        item.category.toLowerCase().contains(query) ||
        item.userName.toLowerCase().contains(query) ||
        item.locationName.toLowerCase().contains(query);
  }

  DataRow _itemRow(AdminItemRecord record) {
    final item = record.item;
    return DataRow(
      cells: [
        DataCell(
          SizedBox(
            width: 210,
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 42,
                    height: 42,
                    child: item.imageUrl == null
                        ? const ColoredBox(
                            color: Color(0xFFE9E4FB),
                            child: Icon(Icons.image_outlined),
                          )
                        : Image.network(
                            item.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.broken_image_outlined),
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        item.category,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        DataCell(AdminStatusPill(status: _typeLabel(item.type))),
        DataCell(Text(item.userName)),
        DataCell(Text(item.locationName)),
        DataCell(Text(DateFormat.yMMMd().format(item.reportedAt))),
        DataCell(
          AdminStatusPill(status: item.isResolved ? 'Resolved' : 'Open'),
        ),
        DataCell(
          IconButton(
            tooltip: item.isResolved ? 'Reopen item' : 'Mark resolved',
            onPressed: () => _confirmResolution(record),
            icon: Icon(
              item.isResolved
                  ? Icons.undo_rounded
                  : Icons.check_circle_outline_rounded,
            ),
          ),
        ),
      ],
    );
  }

  String _typeLabel(ItemType type) => type == ItemType.lost ? 'Lost' : 'Found';

  Future<void> _confirmResolution(AdminItemRecord record) async {
    final item = record.item;
    final nextState = !item.isResolved;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(nextState ? 'Mark item as resolved?' : 'Reopen item?'),
        content: Text(
          'This updates the status of "${item.title}" for Richtrieve users.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(nextState ? 'Mark resolved' : 'Reopen'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(adminServiceProvider).setItemResolved(item.id, nextState);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not update item: $error')));
    }
  }
}
