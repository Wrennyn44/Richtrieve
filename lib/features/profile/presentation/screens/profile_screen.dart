import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/menu_card.dart';
import '../../../../shared/widgets/stat_box.dart';
import '../../../auth/presentation/state/auth_provider.dart';
import '../../../feed/data/models/item_model.dart';
import '../../../feed/presentation/state/feed_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authState = ref.watch(authProvider);
    final itemsAsync = ref.watch(feedItemsProvider);

    final user = authState.user;
    final items = itemsAsync.valueOrNull ?? const <ItemModel>[];
    final reportedCount = user != null
        ? items.where((item) => item.userId == user.id).length
        : 0;
    final resolvedCount = user != null
        ? items.where((item) => item.userId == user.id && item.isResolved).length
        : 0;

    final displayName =
        (user?.name.trim().isNotEmpty ?? false) ? user!.name : 'Campus Student';
    final displayEmail = (user?.email.trim().isNotEmpty ?? false)
        ? user!.email
        : 'Not signed in';

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 52, 20, 26),
              decoration: const BoxDecoration(
                gradient: AppTokens.heroGradient,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(AppTokens.heroBottomRadius),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    'PROFILE',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTokens.heroSubtleText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: 92,
                    height: 92,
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
                      size: 44,
                      color: AppTokens.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    displayName,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displayEmail,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTokens.heroSubtleText,
                    ),
                  ),
                  const SizedBox(height: 22),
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
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MenuCard(
                    icon: Icons.description_outlined,
                    iconColor: AppTokens.primary,
                    iconBackground: AppTokens.primaryContainer,
                    label: 'My reports',
                    onTap: () => context.go('/'),
                  ),
                  const SizedBox(height: 12),
                  MenuCard(
                    icon: Icons.check_circle_outline_rounded,
                    iconColor: AppTokens.found,
                    iconBackground: AppTokens.found.withValues(alpha: 0.14),
                    label: 'Resolved items',
                    onTap: () => context.go('/pending'),
                  ),
                  const SizedBox(height: 36),
                  SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () async {
                        await ref.read(authProvider.notifier).logout();
                        if (!context.mounted) return;
                        context.go('/login');
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTokens.danger,
                        side: const BorderSide(
                          color: AppTokens.danger,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Log out',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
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
    );
  }
}
