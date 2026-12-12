import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/filter_segmented.dart';
import '../../../../shared/widgets/notification_button.dart';
import '../../../../shared/widgets/search_field.dart';
import '../../../feed/data/models/item_model.dart';
import '../../../feed/presentation/state/feed_provider.dart';
import '../../../feed/presentation/widgets/feed_item_card.dart';
import '../../../feed/presentation/widgets/feed_shimmer_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final itemsAsync = ref.watch(feedItemsProvider);
    final selectedType = ref.watch(selectedFeedTypeProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            final _ = await ref.refresh(feedItemsProvider.future);
          },
          child: itemsAsync.when(
            loading: () => ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: 4,
              itemBuilder: (context, index) => index == 0
                  ? _buildHeader(context, selectedType)
                  : const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: FeedShimmerCard(),
                    ),
            ),
            error: (_, _) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                _buildHeader(context, selectedType),
                SizedBox(
                  height: 300,
                  child: EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Could not load reports',
                    subtitle: 'Check your connection and try again.',
                    action: TextButton.icon(
                      onPressed: () => ref.invalidate(feedItemsProvider),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry'),
                    ),
                  ),
                ),
              ],
            ),
            data: (items) {
              final filtered = items.where((item) {
                final matchesType =
                    selectedType == null || selectedType == item.type;
                final query = _searchQuery.trim().toLowerCase();
                final matchesSearch =
                    query.isEmpty ||
                    item.title.toLowerCase().contains(query) ||
                    item.category.toLowerCase().contains(query) ||
                    item.locationName.toLowerCase().contains(query);
                return matchesType && matchesSearch;
              }).toList();

              return ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(bottom: 96),
                itemCount: filtered.isEmpty ? 2 : filtered.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) return _buildHeader(context, selectedType);
                  if (filtered.isEmpty) {
                    return const SizedBox(
                      height: 320,
                      child: EmptyState(
                        title: 'No reports yet',
                        subtitle: 'New reports will show up here.',
                      ),
                    );
                  }
                  final item = filtered[index - 1];
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: RepaintBoundary(
                          child: FeedItemCard(
                            item: item,
                            onTap: () => context.push('/items/${item.id}'),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ItemType? selectedType) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CAMPUS COMMUNITY',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Richtrieve',
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Find or report lost things on campus',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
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
              const SizedBox(height: 18),
              SearchField(
                controller: _searchController,
                hint: 'Search lost or found items',
                onChanged: (value) => setState(() => _searchQuery = value),
                onClear: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
              const SizedBox(height: 14),
              FilterSegmented<ItemType?>(
                selectedValue: selectedType,
                onChanged: (value) =>
                    ref.read(selectedFeedTypeProvider.notifier).state = value,
                options: const [
                  FilterSegmentOption<ItemType?>(
                    value: null,
                    label: 'All',
                  ),
                  FilterSegmentOption<ItemType?>(
                    value: ItemType.lost,
                    label: 'Lost',
                    dotColor: AppTokens.lost,
                  ),
                  FilterSegmentOption<ItemType?>(
                    value: ItemType.found,
                    label: 'Found',
                    dotColor: AppTokens.found,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
