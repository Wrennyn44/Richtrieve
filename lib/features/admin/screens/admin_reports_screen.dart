import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../models/admin_item_record.dart';
import '../services/admin_service.dart';
import '../widgets/admin_common.dart';

class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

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
    final resolved = items.where((record) => record.item.isResolved).length;
    final pendingClaims = claims
        .where((claim) => claim.status.toLowerCase() == 'pending')
        .length;
    final categoryCounts = <String, int>{};
    for (final record in items) {
      categoryCounts.update(
        record.item.category,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    final maxCategoryCount = categoryCounts.values.fold<int>(
      0,
      (largest, count) => count > largest ? count : largest,
    );
    final monthlyCounts = _lastSixMonths(items);
    final maxMonthlyCount = monthlyCounts.values.fold<int>(
      0,
      (largest, count) => count > largest ? count : largest,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AdminPageHeader(
            title: 'Reports & analytics',
            subtitle: 'A summary of activity from current Firestore records.',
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
                label: 'Item reports',
                value: items.length.toString(),
                icon: Icons.inventory_2_outlined,
                color: AppTokens.primary,
              ),
              AdminStatCard(
                label: 'Resolved items',
                value: resolved.toString(),
                icon: Icons.task_alt_rounded,
                color: AppTokens.found,
              ),
              AdminStatCard(
                label: 'Claims awaiting review',
                value: pendingClaims.toString(),
                icon: Icons.pending_actions_rounded,
                color: const Color(0xFFB36B00),
              ),
            ],
          ),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 820;
              final monthly = _MonthlyChart(
                counts: monthlyCounts,
                maxCount: maxMonthlyCount,
              );
              final categories = _CategoryChart(
                counts: categoryCounts,
                maxCount: maxCategoryCount,
              );
              if (!isWide) {
                return Column(
                  children: [monthly, const SizedBox(height: 16), categories],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: monthly),
                  const SizedBox(width: 16),
                  Expanded(child: categories),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          const Text(
            'Reports show only records returned by the configured Firestore queries.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Map<String, int> _lastSixMonths(List<AdminItemRecord> items) {
    final now = DateTime.now();
    final months = List.generate(
      6,
      (index) => DateTime(now.year, now.month - 5 + index),
    );
    final counts = <String, int>{
      for (final month in months) DateFormat('MMM').format(month): 0,
    };
    for (final record in items) {
      final date = record.item.reportedAt;
      final key = DateFormat('MMM').format(DateTime(date.year, date.month));
      if (counts.containsKey(key)) counts.update(key, (value) => value + 1);
    }
    return counts;
  }
}

class _MonthlyChart extends StatelessWidget {
  const _MonthlyChart({required this.counts, required this.maxCount});

  final Map<String, int> counts;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    return AdminPanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Reports by month',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 18),
          for (final entry in counts.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: Row(
                children: [
                  SizedBox(width: 40, child: Text(entry.key)),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: maxCount == 0 ? 0 : entry.value / maxCount,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(8),
                      color: AppTokens.primary,
                      backgroundColor: AppTokens.primary.withValues(alpha: 0.1),
                    ),
                  ),
                  SizedBox(
                    width: 34,
                    child: Text(
                      '${entry.value}',
                      textAlign: TextAlign.right,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryChart extends StatelessWidget {
  const _CategoryChart({required this.counts, required this.maxCount});

  final Map<String, int> counts;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return AdminPanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Items by category',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 18),
          if (entries.isEmpty)
            const Text('No categorized reports available.')
          else
            for (final entry in entries.take(8))
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    SizedBox(
                      width: 90,
                      child: Text(
                        entry.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: maxCount == 0 ? 0 : entry.value / maxCount,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                        color: AppTokens.found,
                        backgroundColor: AppTokens.found.withValues(alpha: 0.1),
                      ),
                    ),
                    SizedBox(
                      width: 34,
                      child: Text(
                        '${entry.value}',
                        textAlign: TextAlign.right,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
