import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/admin_user.dart';
import '../services/admin_service.dart';
import '../widgets/admin_common.dart';

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  final _searchController = TextEditingController();
  String _roleFilter = 'All roles';
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider);
    return usersAsync.when(
      loading: () => const AdminLoadState(isLoading: true),
      error: (error, _) => AdminLoadState(
        isLoading: false,
        error: error,
        onRetry: () => ref.invalidate(adminUsersProvider),
      ),
      data: (users) {
        final filtered = users.where(_matches).toList()
          ..sort((a, b) => a.user.name.compareTo(b.user.name));
        return Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminPageHeader(
                title: 'User management',
                subtitle: 'Search registered accounts and review their profile details.',
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AdminSearchField(
                    controller: _searchController,
                    hint: 'Search name, username, email or student ID',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  DropdownButton<String>(
                    value: _roleFilter,
                    items: const [
                      DropdownMenuItem(
                        value: 'All roles',
                        child: Text('All roles'),
                      ),
                      DropdownMenuItem(value: 'Admin', child: Text('Admin')),
                      DropdownMenuItem(value: 'Member', child: Text('Member')),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _roleFilter = value);
                    },
                  ),
                  Text(
                    '${filtered.length} accounts',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: filtered.isEmpty
                    ? AdminLoadState(
                        isLoading: false,
                        emptyMessage: users.isEmpty
                            ? 'No registered users were found.'
                            : 'No users match these filters.',
                      )
                    : AdminPanelCard(
                        padding: EdgeInsets.zero,
                        child: SingleChildScrollView(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columns: const [
                                DataColumn(label: Text('USER')),
                                DataColumn(label: Text('USERNAME')),
                                DataColumn(label: Text('STUDENT ID')),
                                DataColumn(label: Text('ROLE')),
                                DataColumn(label: Text('STATUS')),
                                DataColumn(label: Text('JOINED')),
                                DataColumn(label: Text('')),
                              ],
                              rows: filtered.map(_userRow).toList(),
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

  bool _matches(AdminUser record) {
    if (_roleFilter != 'All roles' &&
        record.role.toLowerCase() != _roleFilter.toLowerCase()) {
      return false;
    }
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return true;
    final user = record.user;
    return user.name.toLowerCase().contains(query) ||
        user.email.toLowerCase().contains(query) ||
        (user.username?.toLowerCase().contains(query) ?? false) ||
        (user.studentId?.toLowerCase().contains(query) ?? false);
  }

  DataRow _userRow(AdminUser record) {
    final user = record.user;
    return DataRow(
      cells: [
        DataCell(
          SizedBox(
            width: 220,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        DataCell(
          Text(user.username?.isNotEmpty == true ? user.username! : '—'),
        ),
        DataCell(
          Text(user.studentId?.isNotEmpty == true ? user.studentId! : '—'),
        ),
        DataCell(AdminStatusPill(status: record.role)),
        DataCell(AdminStatusPill(status: record.status)),
        DataCell(
          Text(
            record.createdAt == null
                ? '—'
                : DateFormat.yMMMd().format(record.createdAt!),
          ),
        ),
        DataCell(
          IconButton(
            tooltip: 'View user details',
            onPressed: () => _showUserDetails(record),
            icon: const Icon(Icons.open_in_new_rounded),
          ),
        ),
      ],
    );
  }

  void _showUserDetails(AdminUser record) {
    final user = record.user;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(user.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailLine(label: 'Email', value: user.email),
            _DetailLine(label: 'Username', value: user.username ?? '—'),
            _DetailLine(label: 'Student ID', value: user.studentId ?? '—'),
            _DetailLine(label: 'Role', value: record.role),
            _DetailLine(label: 'Account status', value: record.status),
            _DetailLine(label: 'User ID', value: user.id),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(child: SelectableText(value)),
      ],
    ),
  );
}
