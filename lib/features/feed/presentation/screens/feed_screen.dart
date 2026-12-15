import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../shared/widgets/skeleton_loader.dart';
import '../../data/models/item_model.dart';
import '../state/feed_provider.dart';
import '../widgets/empty_feed_view.dart';
import '../widgets/feed_item_card.dart';

class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  static const List<String> categories = [
    'All',
    'Pets',
    'Electronics',
    'Keys',
    'Wallets',
    'Bags',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(feedItemsProvider);
    final selectedType = ref.watch(selectedFeedTypeProvider);
    final selectedCat = ref.watch(selectedCategoryProvider);
    final searchQuery = ref.watch(feedSearchQueryProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Community'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Filter Radius',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Radius filtering is not available in this build.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              style: const TextStyle(color: AppColors.textPrimary),
              onChanged: (val) =>
                  ref.read(feedSearchQueryProvider.notifier).state = val,
              decoration: InputDecoration(
                hintText: 'Search items, landmarks, brands...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.textMuted,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () =>
                            ref.read(feedSearchQueryProvider.notifier).state =
                                '',
                      )
                    : null,
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<ItemType?>(
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return AppColors.primary;
                    }
                    return AppColors.surface;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    return states.contains(WidgetState.selected)
                        ? Colors.white
                        : AppColors.textSecondary;
                  }),
                  side: const WidgetStatePropertyAll(
                    BorderSide(color: AppColors.border),
                  ),
                ),
                segments: const [
                  ButtonSegment(value: null, label: Text('All')),
                  ButtonSegment(
                    value: ItemType.lost,
                    label: Text('Lost'),
                    icon: Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: AppColors.lost,
                    ),
                  ),
                  ButtonSegment(
                    value: ItemType.found,
                    label: Text('Found'),
                    icon: Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                      color: AppColors.found,
                    ),
                  ),
                ],
                selected: {selectedType},
                onSelectionChanged: (set) =>
                    ref.read(selectedFeedTypeProvider.notifier).state =
                        set.first,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: categories.map((cat) {
                final isSelected = selectedCat == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (_) {
                      ref.read(selectedCategoryProvider.notifier).state = cat;
                    },
                    backgroundColor: AppColors.surface,
                    selectedColor: AppColors.primaryLight,
                    checkmarkColor: AppColors.primary,
                    labelStyle: TextStyle(
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: itemsAsync.when(
              data: (items) {
                if (items.isEmpty) {
                  return EmptyFeedView(
                    searchQuery: searchQuery,
                    onReset: () {
                      ref.read(feedSearchQueryProvider.notifier).state = '';
                      ref.read(selectedCategoryProvider.notifier).state = 'All';
                      ref.read(selectedFeedTypeProvider.notifier).state = null;
                    },
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    final _ = await ref.refresh(allItemsStreamProvider.future);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return FeedItemCard(
                        item: item,
                        onTap: () => context.push('/items/${item.id}'),
                      );
                    },
                  ),
                );
              },
              loading: () => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: 3,
                separatorBuilder: (_, _) => const SizedBox(height: 16),
                itemBuilder: (_, _) => const SkeletonCard(),
              ),
              error: (err, _) => Center(
                child: Text(
                  backendReadErrorMessage(err),
                  style: const TextStyle(color: AppColors.lost),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
