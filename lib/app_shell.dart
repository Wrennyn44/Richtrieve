import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/constants/app_colors.dart';
import 'features/map/presentation/state/map_provider.dart';

class AppShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hideNavigationBar =
        ref.watch(mapFullscreenProvider) && navigationShell.currentIndex == 1;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.deepNavy, Color(0xFF1E1B4B), Color(0xFF312E81)],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: false,
        body: navigationShell,
        bottomNavigationBar: hideNavigationBar
            ? null
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFE9E7F5)),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.deepNavy.withValues(alpha: 0.18),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: NavigationBarTheme(
                      data: NavigationBarThemeData(
                        height: 72,
                        backgroundColor: Colors.white,
                        surfaceTintColor: Colors.transparent,
                        indicatorColor: AppColors.primary,
                        indicatorShape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        labelBehavior:
                            NavigationDestinationLabelBehavior.alwaysShow,
                        iconTheme: WidgetStateProperty.resolveWith((states) {
                          return IconThemeData(
                            color: states.contains(WidgetState.selected)
                                ? Colors.white
                                : AppColors.textMuted,
                          );
                        }),
                        labelTextStyle: WidgetStateProperty.resolveWith((
                          states,
                        ) {
                          return TextStyle(
                            color: states.contains(WidgetState.selected)
                                ? AppColors.primary
                                : AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: states.contains(WidgetState.selected)
                                ? FontWeight.w700
                                : FontWeight.w500,
                          );
                        }),
                      ),
                      child: NavigationBar(
                        height: 72,
                        selectedIndex: navigationShell.currentIndex,
                        onDestinationSelected: (idx) {
                          navigationShell.goBranch(
                            idx,
                            initialLocation:
                                idx == navigationShell.currentIndex,
                          );
                        },
                        destinations: const [
                          NavigationDestination(
                            icon: Icon(Icons.dynamic_feed_outlined),
                            selectedIcon: Icon(Icons.dynamic_feed),
                            label: 'Feed',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.map_outlined),
                            selectedIcon: Icon(Icons.map),
                            label: 'Map',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.pending_actions_outlined),
                            selectedIcon: Icon(Icons.pending_actions),
                            label: 'Pending',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.person_outline),
                            selectedIcon: Icon(Icons.person),
                            label: 'Profile',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.settings_outlined),
                            selectedIcon: Icon(Icons.settings),
                            label: 'Settings',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        floatingActionButton: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.5),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: FloatingActionButton(
            heroTag: 'main_submit_fab',
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            splashColor: AppColors.primaryDark,
            shape: const CircleBorder(),
            elevation: 4,
            highlightElevation: 7,
            onPressed: () => context.push('/submit'),
            tooltip: 'Report Item (Photo-First)',
            child: const Icon(Icons.add, size: 28),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      ),
    );
  }
}
