import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/notification_button.dart';
import '../state/feed_provider.dart';
import '../widgets/feed_item_card.dart';
import '../widgets/feed_shimmer_card.dart';

class PendingScreen extends ConsumerWidget {
  const PendingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final pendingItems = ref.watch(pendingItemsProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pending reports',
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 4),
                        pendingItems.when(
                          data: (items) => Text(
                            '${items.length} unresolved',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          loading: () => Text(
                            'Loading unresolved reports…',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          error: (_, _) => Text(
                            'Unavailable',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  NotificationButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('No new notifications.'),
                          ),
                        );
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: pendingItems.when(
                loading: () => ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: 3,
                  itemBuilder: (_, _) => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: FeedShimmerCard(),
                  ),
                ),
                error: (error, _) => EmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: 'Couldn’t load pending reports',
                  subtitle: backendReadErrorMessage(error),
                  action: TextButton.icon(
                    onPressed: () => ref.invalidate(allItemsStreamProvider),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Try again'),
                  ),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const EmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: AppTokens.found,
                      iconSize: 48,
                      title: 'You’re all caught up',
                      subtitle: 'No unresolved reports right now.',
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: FeedItemCard(
                          item: item,
                          onTap: () => context.push('/items/${item.id}'),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
