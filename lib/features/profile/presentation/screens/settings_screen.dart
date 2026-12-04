import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../shared/widgets/app_sidebar.dart';
import '../../../../shared/widgets/filter_segmented.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _sidebarOpen = false;

  void _toggleSidebar() {
    setState(() => _sidebarOpen = !_sidebarOpen);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 20, 12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: IconButton(
                          tooltip: 'Toggle sidebar',
                          onPressed: _toggleSidebar,
                          style: IconButton.styleFrom(
                            backgroundColor: colorScheme.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: colorScheme.outline),
                            ),
                          ),
                          icon: const Icon(Icons.menu_rounded),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        'Settings',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    children: [
                      Text(
                        'Appearance',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surface,
                          borderRadius:
                              BorderRadius.circular(AppTokens.cardRadius),
                          border: Border.all(color: colorScheme.outline),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Dark mode',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            Switch(
                              value: isDark,
                              onChanged: (value) {
                                ref
                                    .read(themeModeProvider.notifier)
                                    .setThemeMode(
                                      value ? ThemeMode.dark : ThemeMode.light,
                                    );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilterSegmented<ThemeMode>(
                        selectedValue: themeMode,
                        onChanged: (mode) {
                          ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(mode);
                        },
                        options: const [
                          FilterSegmentOption<ThemeMode>(
                            value: ThemeMode.light,
                            label: 'Light',
                          ),
                          FilterSegmentOption<ThemeMode>(
                            value: ThemeMode.dark,
                            label: 'Dark',
                          ),
                          FilterSegmentOption<ThemeMode>(
                            value: ThemeMode.system,
                            label: 'System',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          AppSidebar(
            isOpen: _sidebarOpen,
            onClose: () => setState(() => _sidebarOpen = false),
            header: 'SETTINGS',
            selectedId: 'appearance',
            items: const [
              AppSidebarItem(
                id: 'appearance',
                label: 'Appearance',
              ),
              AppSidebarItem(
                id: 'profile',
                label: 'Profile',
                icon: Icons.person_outline_rounded,
              ),
            ],
            onSelected: (id) {
              setState(() => _sidebarOpen = false);
              if (id == 'profile') {
                context.go('/profile');
              }
            },
          ),
        ],
      ),
    );
  }
}
