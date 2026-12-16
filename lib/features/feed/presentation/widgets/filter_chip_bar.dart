import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/item_model.dart';
import '../state/feed_provider.dart';

class FilterChipBar extends ConsumerWidget {
  const FilterChipBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentFilter = ref.watch(selectedFeedTypeProvider);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('All Items'),
            selected: currentFilter == null,
            onSelected: (_) =>
                ref.read(selectedFeedTypeProvider.notifier).state = null,
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Lost'),
            selected: currentFilter == ItemType.lost,
            onSelected: (_) =>
                ref.read(selectedFeedTypeProvider.notifier).state =
                    ItemType.lost,
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Found'),
            selected: currentFilter == ItemType.found,
            onSelected: (_) =>
                ref.read(selectedFeedTypeProvider.notifier).state =
                    ItemType.found,
          ),
        ],
      ),
    );
  }
}
