import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/notification_button.dart';
import '../../../auth/presentation/state/auth_provider.dart';
import '../../../submission/presentation/screens/submit_screen.dart';
import '../../data/models/item_model.dart';
import '../state/feed_provider.dart';

class MyReportsScreen extends ConsumerStatefulWidget {
  const MyReportsScreen({super.key});

  @override
  ConsumerState<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends ConsumerState<MyReportsScreen> {
  String _statusFilter = 'All';

  static const _filters = [
    ('All', 'All'),
    ('pending', 'Pending'),
    ('under_review', 'Under Review'),
    ('approved', 'Approved'),
    ('needs_revision', 'Needs Revision'),
    ('rejected', 'Rejected'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(authProvider).user;
    final myItemsAsync = ref.watch(myItemsStreamProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('My Reports'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: NotificationButton(),
          ),
        ],
      ),
      body: user == null
          ? EmptyState(
              icon: Icons.lock_outline_rounded,
              title: 'Sign in to track your reports',
              subtitle:
                  'Your submitted lost and found reports and their verification status appear here.',
              action: FilledButton(
                onPressed: () => context.go('/login'),
                child: const Text('Sign in'),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      for (final (value, label) in _filters) ...[
                        ChoiceChip(
                          label: Text(label),
                          selected: _statusFilter == value,
                          onSelected: (_) =>
                              setState(() => _statusFilter = value),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: myItemsAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    error: (error, _) => EmptyState(
                      icon: Icons.cloud_off_outlined,
                      title: 'Could not load your reports',
                      subtitle: backendReadErrorMessage(error),
                      action: TextButton.icon(
                        onPressed: () => ref.invalidate(myItemsStreamProvider),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ),
                    data: (items) {
                      final filtered = _statusFilter == 'All'
                          ? items
                          : items
                                .where((i) => i.approvalStatus == _statusFilter)
                                .toList();
                      if (filtered.isEmpty) {
                        return EmptyState(
                          icon: Icons.inventory_2_outlined,
                          title: items.isEmpty
                              ? 'No submitted reports yet'
                              : 'No reports in this status',
                          subtitle: items.isEmpty
                              ? 'Submit a lost or found item report to track its verification progress.'
                              : 'Try selecting another status filter.',
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) =>
                            _MyReportCard(item: filtered[index]),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class _MyReportCard extends StatelessWidget {
  const _MyReportCard({required this.item});

  final ItemModel item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final (badgeColor, badgeBg) = _statusColors(item.approvalStatus);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.imageUrl != null && item.imageUrl!.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    item.imageUrl!,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _PlaceholderThumb(
                      color: colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.type == ItemType.lost ? 'Lost' : 'Found'} · ${item.category} · ${item.locationName}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Submitted ${DateFormat.yMMMd().add_jm().format(item.reportedAt.toLocal())}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.approvalStatusLabel,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (item.reviewedAt != null) ...[
            const SizedBox(height: 8),
            Text(
              'Last reviewed ${DateFormat.yMMMd().add_jm().format(item.reviewedAt!.toLocal())}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (item.adminRemarks != null &&
              item.adminRemarks!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Administrator remarks',
                    style: TextStyle(
                      color: badgeColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.adminRemarks!,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
          if (item.needsRevision || item.approvalStatus == 'approved') ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (item.approvalStatus == 'approved')
                  TextButton.icon(
                    onPressed: () => context.push('/items/${item.id}'),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('View public listing'),
                  ),
                if (item.needsRevision)
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SubmitScreen(existingItem: item),
                        ),
                      );
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit & Resubmit'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  (Color, Color) _statusColors(String status) {
    return switch (status) {
      'approved' => (AppTokens.found, AppTokens.found.withValues(alpha: 0.14)),
      'rejected' => (AppTokens.lost, AppTokens.lost.withValues(alpha: 0.14)),
      'needs_revision' => (const Color(0xFF9A5B00), const Color(0xFFFFF4E0)),
      'under_review' => (AppTokens.primary, const Color(0xFFECE7FF)),
      _ => (const Color(0xFF525870), const Color(0xFFF0F1F6)),
    };
  }
}

class _PlaceholderThumb extends StatelessWidget {
  const _PlaceholderThumb({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      color: color,
      child: const Icon(Icons.image_outlined),
    );
  }
}
