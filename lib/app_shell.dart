import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/map/presentation/state/map_provider.dart';
import 'shared/widgets/app_bottom_nav.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final hideNavigationBar =
        ref.watch(mapFullscreenProvider) && navigationShell.currentIndex == 1;
    final isFeedTab = navigationShell.currentIndex == 0;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: navigationShell,
      bottomNavigationBar: hideNavigationBar
          ? null
          : AppBottomNav(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: (index) {
                navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                );
              },
            ),
      floatingActionButton: isFeedTab
          ? SizedBox(
              height: 56,
              child: FloatingActionButton.extended(
                heroTag: 'main_submit_fab',
                onPressed: () => context.push('/submit'),
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                elevation: 2,
                shape: const StadiumBorder(),
                label: const Text(
                  '+ Report item',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}
