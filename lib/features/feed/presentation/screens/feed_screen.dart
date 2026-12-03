import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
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
    'Bags'
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(feedItemsProvider);
    final selectedType = ref.watch(selectedFeedTypeProvider);
    final selectedCat = ref.watch(selectedCategoryProvider);
    final searchQuery = ref.watch(feedSearchQueryProvider);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.deepNavy,
            Color(0xFF1E1B4B),
            Color(0xFF312E81),
          ],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Community Richtrieve'),
          actions: [
            IconButton(
              icon: const Icon(Icons.tune_rounded),
              tooltip: 'Filter Radius',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          'Radius set to 5 miles around current location')),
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
                style: const TextStyle(color: Colors.white),
                onChanged: (val) =>
                    ref.read(feedSearchQueryProvider.notifier).state = val,
                decoration: InputDecoration(
                  hintText: 'Search items, landmarks, brands...',
                  prefixIcon: const Icon(Icons.search, color: Colors.white70),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear,
                              size: 18, color: Colors.white70),
                          onPressed: () => ref
                              .read(feedSearchQueryProvider.notifier)
                              .state = '',
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.08),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        BorderSide(color: Colors.white.withValues(alpha: 0.18)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        BorderSide(color: Colors.white.withValues(alpha: 0.18)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: AppColors.primary, width: 1.5),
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
                        return Colors.white.withValues(alpha: 0.18);
                      }
                      return Colors.transparent;
                    }),
                    foregroundColor: WidgetStateProperty.resolveWith((states) {
                      return Colors.white;
                    }),
                  ),
                  segments: const [
                    ButtonSegment(value: null, label: Text('All')),
                    ButtonSegment(
                      value: ItemType.lost,
                      label: Text('Lost'),
                      icon: Icon(Icons.warning_amber_rounded,
                          size: 16, color: AppColors.lost),
                    ),
                    ButtonSegment(
                      value: ItemType.found,
                      label: Text('Found'),
                      icon: Icon(Icons.check_circle_outline_rounded,
                          size: 16, color: AppColors.found),
                    ),
                  ],
                  selected: {selectedType},
                  onSelectionChanged: (set) => ref
                      .read(selectedFeedTypeProvider.notifier)
                      .state = set.first,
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
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      selectedColor: AppColors.primary.withValues(alpha: 0.25),
                      checkmarkColor: Colors.white,
                      labelStyle: TextStyle(
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? Colors.white : Colors.white70,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isSelected
                              ? AppColors.primary
                              : Colors.white.withValues(alpha: 0.18),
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
                        ref.read(selectedCategoryProvider.notifier).state =
                            'All';
                        ref.read(selectedFeedTypeProvider.notifier).state =
                            null;
                      },
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () async => ref.refresh(feedItemsProvider),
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
                  child: Text('Error: $err',
                      style: const TextStyle(color: AppColors.lost)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
