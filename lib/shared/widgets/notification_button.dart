import 'package:flutter/material.dart';

import 'hover_lift.dart';

class NotificationButton extends StatelessWidget {
  const NotificationButton({
    super.key,
    required this.onPressed,
    this.translucent = false,
  });

  final VoidCallback onPressed;
  final bool translucent;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(12);

    return Tooltip(
      message: 'Notifications',
      child: HoverLift(
        onTap: onPressed,
        borderRadius: radius,
        hoverShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
        child: Container(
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
      ),
    );
  }
}
