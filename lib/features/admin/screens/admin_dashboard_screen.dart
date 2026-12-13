import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../models/admin_claim.dart';
import '../models/admin_item_record.dart';
import '../models/admin_user.dart';
import '../services/admin_service.dart';
import '../widgets/admin_common.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(adminUsersProvider);
    final itemsAsync = ref.watch(adminItemsProvider);
    final claimsAsync = ref.watch(adminClaimsProvider);
    final error = usersAsync.error ?? itemsAsync.error ?? claimsAsync.error;

    if (error != null) {
      return AdminLoadState(
        isLoading: false,
        error: error,
        onRetry: () {
          ref.invalidate(adminUsersProvider);
          ref.invalidate(adminItemsProvider);
          ref.invalidate(adminClaimsProvider);
        },
      );
    }
    if (!usersAsync.hasValue || !itemsAsync.hasValue || !claimsAsync.hasValue) {
      return const AdminLoadState(isLoading: true);
    }

    final users = usersAsync.requireValue;
    final items = itemsAsync.requireValue;
    final claims = claimsAsync.requireValue;
    final unresolved = items.where((record) => !record.item.isResolved).length;
    final pendingClaims = claims
        .where((claim) => claim.status.toLowerCase() == 'pending')
        .length;
    final pendingIdentity = items
        .where((record) => record.identityStatus.toLowerCase() == 'pending')
        .length;
    final recentItems = [...items]
      ..sort((a, b) => b.item.reportedAt.compareTo(a.item.reportedAt));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminPageHeader(
            title: 'Dashboard',
            subtitle: 'A live overview of Richtrieve campus activity.',
            trailing: FilledButton.icon(
              onPressed: () => context.go('/admin/items'),
              icon: const Icon(Icons.inventory_2_outlined),
              label: const Text('Manage items'),
            ),
          ),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              AdminStatCard(
                label: 'Registered users',
                value: users.length.toString(),
                icon: Icons.people_outline_rounded,
                color: const Color(0xFF3986C8),
              ),
              AdminStatCard(
                label: 'Open reports',
                value: unresolved.toString(),
                icon: Icons.inventory_2_outlined,
                color: AppTokens.primary,
              ),
              AdminStatCard(
                label: 'Identity reviews',
                value: pendingIdentity.toString(),
                icon: Icons.verified_user_outlined,
                color: const Color(0xFFB36B00),
              ),
              AdminStatCard(
                label: 'Pending claims',
                value: pendingClaims.toString(),
                icon: Icons.fact_check_outlined,
                color: AppTokens.found,
              ),
            ],
          ),
          const SizedBox(height: 26),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent item reports',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/admin/items'),
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AdminPanelCard(
            padding: EdgeInsets.zero,
            child: recentItems.isEmpty
                ? const SizedBox(
                    height: 140,
                    child: AdminLoadState(
                      isLoading: false,
                      emptyMessage: 'No item reports have been submitted yet.',
                    ),
                  )
                : Column(
                    children: [
                      for (final record in recentItems.take(6))
                        _RecentItemRow(record: record),
                    ],
                  ),
          ),
          const SizedBox(height: 20),
          const _AdminDataNote(),
        ],
      ),
    );
  }
}

class _RecentItemRow extends StatelessWidget {
  const _RecentItemRow({required this.record});

  final AdminItemRecord record;

  @override
  Widget build(BuildContext context) {
    final item = record.item;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppTokens.primary.withValues(alpha: 0.1),
        child: Icon(
          item.type.name == 'lost'
              ? Icons.search_rounded
              : Icons.check_circle_outline_rounded,
          color: AppTokens.primary,
        ),
      ),
      title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('${item.userName} · ${item.locationName}'),
      trailing: AdminStatusPill(status: item.isResolved ? 'Resolved' : 'Open'),
    );
  }
}

class _AdminDataNote extends StatelessWidget {
  const _AdminDataNote();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Dashboard totals reflect the latest Firestore records available to this administrator.',
      style: Theme.of(context).textTheme.bodySmall,
    );
  }
}

List<AdminUser> sortAdminUsers(List<AdminUser> users) =>
    [...users]..sort((a, b) => a.user.name.compareTo(b.user.name));

List<AdminClaim> sortAdminClaims(List<AdminClaim> claims) =>
    [...claims]..sort((a, b) {
      final aDate = a.submittedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.submittedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
