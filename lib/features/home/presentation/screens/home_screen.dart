import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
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

  static const Color primaryIndigo = Color(0xFF4F46E5);
  static const Color lostRed = Color(0xFFEF4444);
  static const Color foundGreen = Color(0xFF10B981);
  static const Color bgOffWhite = Color(0xFFF8FAFC);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(feedItemsProvider);
    final selectedType = ref.watch(selectedFeedTypeProvider);
    final count = itemsAsync.valueOrNull?.length ?? 0;

    return Scaffold(
      backgroundColor: bgOffWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildGlassHeader(count),
            Expanded(child: _buildFeed(itemsAsync, selectedType)),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // FEED
  // ==========================================
  Widget _buildFeed(
    AsyncValue<List<ItemModel>> itemsAsync,
    ItemType? selectedType,
  ) {
    return itemsAsync.when(
      loading: () => ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: 4,
        itemBuilder: (_, _) => const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: FeedShimmerCard(),
        ),
      ),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 40,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 12),
              const Text(
                'Couldn’t load reports',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Check your connection and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => ref.invalidate(feedItemsProvider),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
      data: (allItems) {
        final filtered = allItems.where((item) {
          final matchesType = selectedType == null || selectedType == item.type;
          final q = _searchQuery.toLowerCase();
          final matchesSearch =
              q.isEmpty ||
              item.title.toLowerCase().contains(q) ||
              item.category.toLowerCase().contains(q) ||
              item.locationName.toLowerCase().contains(q);
          return matchesType && matchesSearch;
        }).toList();

        if (filtered.isEmpty) {
          return _buildEmptyState(selectedType);
        }

        return ListView.builder(
          key: ValueKey('feed_$selectedType'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final item = filtered[index];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: FeedItemCard(
                item: item,
                onTap: () => context.push('/items/${item.id}'),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState(ItemType? filter) {
    final label = switch (filter) {
      ItemType.lost => 'Lost',
      ItemType.found => 'Found',
      _ => '',
    };

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            label.isEmpty ? 'No items found' : 'No $label items found',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 18,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isEmpty
                ? 'New reports will appear here when available.'
                : 'Try adjusting your search or filters.',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // GLASS HEADER + SEARCH BAR + TOGGLE
  // ==========================================
  Widget _buildGlassHeader(int itemsNear) {
    final selectedType = ref.watch(selectedFeedTypeProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CAMPUS COMMUNITY',
                      style: TextStyle(
                        color: primaryIndigo,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Richtrieve',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$itemsNear reports to help reunite people with their things',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: primaryIndigo.withValues(alpha: 0.09),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => context.push('/profile'),
                  child: const SizedBox(
                    width: 46,
                    height: 46,
                    child: Center(
                      child: Text(
                        'AM',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: primaryIndigo,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE7EAF1)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF18264A).withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Search items, places, categories',
                hintStyle: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: primaryIndigo,
                  size: 21,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children:
                [
                  (label: 'All', type: null),
                  (label: 'Lost', type: ItemType.lost),
                  (label: 'Found', type: ItemType.found),
                ].map((option) {
                  final isSelected = selectedType == option.type;
                  Color activeColor = primaryIndigo;
                  if (option.type == ItemType.lost) activeColor = lostRed;
                  if (option.type == ItemType.found) activeColor = foundGreen;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Material(
                        color: isSelected
                            ? activeColor
                            : Colors.white.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            ref.read(selectedFeedTypeProvider.notifier).state =
                                option.type;
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? activeColor
                                    : const Color(0xFFE7EAF1),
                              ),
                            ),
                            child: Text(
                              option.label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 2),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Nearby reports',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => context.go('/map'),
                  icon: const Icon(Icons.map_outlined, size: 17),
                  label: const Text('Map'),
                  style: TextButton.styleFrom(
                    foregroundColor: primaryIndigo,
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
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
