import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../features/notifications/presentation/state/notification_provider.dart';
import '../../features/notifications/presentation/widgets/notifications_sheet.dart';
import 'hover_lift.dart';

class NotificationButton extends ConsumerWidget {
  const NotificationButton({
    super.key,
    this.onPressed,
    this.translucent = false,
  });

  final VoidCallback? onPressed;
  final bool translucent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(12);
    final unreadCount = ref.watch(unreadNotificationCountProvider);

    return Tooltip(
      message: 'Notifications',
      child: HoverLift(
        onTap: onPressed ?? () => showNotificationsSheet(context),
        borderRadius: radius,
        hoverShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: translucent
                    ? Colors.white.withValues(alpha: 0.16)
                    : colorScheme.surface,
                borderRadius: radius,
                border: Border.all(
                  color: translucent
                      ? Colors.white.withValues(alpha: 0.35)
                      : colorScheme.outline,
                ),
              ),
              child: Icon(
                Icons.notifications_none_rounded,
                size: 22,
                color: translucent ? Colors.white : colorScheme.onSurface,
              ),
            ),
            if (unreadCount > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTokens.lost,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  constraints: const BoxConstraints(minWidth: 18),
                  child: Text(
                    unreadCount > 9 ? '9+' : '$unreadCount',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
