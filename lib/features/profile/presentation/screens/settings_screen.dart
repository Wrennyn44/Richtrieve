import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../shared/widgets/app_sidebar.dart';
import '../../../../shared/widgets/hover_lift.dart';
import '../../../../shared/widgets/info_card.dart';
import '../../../../shared/widgets/menu_row.dart';
import '../../../../shared/widgets/notification_button.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/stat_box.dart';
import '../../../auth/presentation/state/auth_provider.dart';
import '../../../feed/data/models/item_model.dart';
import '../../../feed/presentation/state/feed_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _sidebarOpen = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final authState = ref.watch(authProvider);
    final itemsAsync = ref.watch(feedItemsProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    final user = authState.user;
    final items = itemsAsync.valueOrNull ?? const <ItemModel>[];
    final reportedCount = user != null
        ? items.where((item) => item.userId == user.id).length
        : 0;
    final resolvedCount = user != null
        ? items
              .where((item) => item.userId == user.id && item.isResolved)
              .length
        : 0;

    final fullName = (user?.name.trim().isNotEmpty ?? false)
        ? user!.name.trim()
        : 'Campus Student';
    final nameParts = fullName.split(RegExp(r'\s+'));
    final firstName = nameParts.isNotEmpty ? nameParts.first : '—';
    final lastName = nameParts.length > 1
        ? nameParts.sublist(1).join(' ')
        : '—';
    final email = (user?.email.trim().isNotEmpty ?? false)
        ? user!.email.trim()
        : '—';
    final username = (user?.username?.trim().isNotEmpty ?? false)
        ? user!.username!.trim()
        : '—';
    final studentId = (user?.studentId?.trim().isNotEmpty ?? false)
        ? user!.studentId!.trim()
        : '—';

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 48, 20, 26),
                  decoration: const BoxDecoration(
                    gradient: AppTokens.heroGradient,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(AppTokens.heroBottomRadius),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Tooltip(
                            message: 'Toggle sidebar',
                            child: HoverLift(
                              onTap: () =>
                                  setState(() => _sidebarOpen = !_sidebarOpen),
                              borderRadius: BorderRadius.circular(12),
                              hoverShadow: [
                                BoxShadow(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.28,
                                  ),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.menu_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'PROFILE & SETTINGS',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppTokens.heroSubtleText,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                          NotificationButton(
                            translucent: true,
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
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: AppTokens.primaryContainer,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTokens.avatarRing,
                            width: 4,
                          ),
                        ),
                        child: const Icon(
                          Icons.person_outline_rounded,
                          size: 40,
                          color: AppTokens.primary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        fullName,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: StatBox(
                              count: reportedCount,
                              label: 'Reported',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: StatBox(
                              count: resolvedCount,
                              label: 'Resolved',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionHeader(
                        title: 'MY INFORMATION',
                        actionLabel: 'Edit',
                        onAction: () {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Profile editing is not available in this build.',
                                ),
                              ),
                            );
                        },
                      ),
                      const SizedBox(height: 8),
                      InfoCard(
                        rows: [
                          InfoRowData(label: 'First name', value: firstName),
                          InfoRowData(label: 'Last name', value: lastName),
                          InfoRowData(label: 'Username', value: username),
                          InfoRowData(label: 'Email', value: email),
                          InfoRowData(label: 'Student ID', value: studentId),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const SectionHeader(title: 'ACTIVITY'),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: colorScheme.outline),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            MenuRow(
                              icon: Icons.description_outlined,
                              iconColor: AppTokens.primary,
                              iconBackground: AppTokens.primaryContainer,
                              label: 'My reports',
                              onTap: () => context.push('/my-reports'),
                            ),
                            const Divider(height: 1),
                            MenuRow(
                              icon: Icons.check_circle_outline_rounded,
                              iconColor: AppTokens.found,
                              iconBackground: AppTokens.found.withValues(
                                alpha: 0.14,
                              ),
                              label: 'Resolved items',
                              onTap: () => context.go('/pending'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      HoverLift(
                        borderRadius: BorderRadius.circular(16),
                        hoverColor: AppTokens.danger.withValues(alpha: 0.08),
                        onTap: () async {
                          try {
                            await ref.read(authProvider.notifier).logout();
                            if (!context.mounted) return;
                            context.go('/login');
                          } catch (_) {
                            if (!context.mounted) return;
                            final message =
                                ref.read(authProvider).error ??
                                'Unable to log out. Please try again.';
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(message),
                                  backgroundColor: AppTokens.danger,
                                ),
                              );
                          }
                        },
                        child: Container(
                          height: 52,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppTokens.danger,
                              width: 1.5,
                            ),
                          ),
                          child: const Center(
                            child: Text(
                              'Log out',
                              style: TextStyle(
                                color: AppTokens.danger,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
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
            isDarkMode: isDark,
            onDarkModeChanged: (value) {
              ref
                  .read(themeModeProvider.notifier)
                  .setThemeMode(value ? ThemeMode.dark : ThemeMode.light);
            },
          ),
        ],
      ),
    );
  }
}
