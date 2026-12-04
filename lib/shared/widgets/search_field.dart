import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'hover_lift.dart';

class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasText = controller.text.isNotEmpty;
    final radius = BorderRadius.circular(AppTokens.searchRadius);

    return HoverLift(
      pressScale: 1.0,
      borderRadius: radius,
      hoverShadow: [
        BoxShadow(
          color: colorScheme.primary.withValues(alpha: 0.14),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ],
      child: SizedBox(
        height: 56,
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          textInputAction: TextInputAction.search,
          style: theme.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: colorScheme.primary,
              size: 22,
            ),
            suffixIcon: hasText && onClear != null
                ? IconButton(
                    tooltip: 'Clear search',
                    onPressed: onClear,
                    icon: const Icon(Icons.close_rounded, size: 18),
                  )
                : null,
            filled: true,
            fillColor: colorScheme.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: colorScheme.primary, width: 2),
            ),
          ),
        ),
      ),
    );
  }
}
