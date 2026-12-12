import 'dart:math' as math;

import 'package:flutter/material.dart';

class AppTokens {
  AppTokens._();

  // Light palette
  static const Color backgroundLight = Color(0xFFF7F7F5);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE6E6EA);
  static const Color segmentedBgLight = Color(0xFFEDEDF0);

  static const Color textPrimaryLight = Color(0xFF1B1B3A);
  static const Color textMutedLight = Color(0xFF5C5C6B);

  // Dark palette
  static const Color backgroundDark = Color(0xFF11121B);
  static const Color surfaceDark = Color(0xFF1B1D2A);
  static const Color borderDark = Color(0xFF2C2F42);
  static const Color segmentedBgDark = Color(0xFF25283A);

  static const Color textPrimaryDark = Color(0xFFF4F4F8);
  static const Color textMutedDark = Color(0xFFA6A8BA);

  // Brand & semantic colors
  static const Color primary = Color(0xFF5B3FD9);
  static const Color primaryDark = Color(0xFF4A2FC4);
  static const Color primaryContainer = Color(0xFFE9E4FB);
  static const Color avatarRing = Color(0xFF8E7BF0);
  static const Color heroSubtleText = Color(0xFFD6CEFA);

  static const Color lost = Color(0xFFD9480F);
  static const Color found = Color(0xFF2E7D5B);
  static const Color danger = Color(0xFFB3261E);

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF1B1B3A), Color(0xFF3A28A8), Color(0xFF5B3FD9)],
    transform: GradientRotation(160 * math.pi / 180),
  );

  // Radii
  static const double cardRadius = 14;
  static const double buttonRadius = 16;
  static const double searchRadius = 28;
  static const double heroBottomRadius = 32;
  static const double minTouchTarget = 44;
}

class AppTheme {
  AppTheme._();

  static TextTheme _buildTextTheme(TextTheme base, Color primary, Color muted) {
    final inter = base.apply(
      fontFamily: 'Inter',
      fontFamilyFallback: const [
        '-apple-system',
        'BlinkMacSystemFont',
        'Segoe UI',
        'sans-serif',
      ],
    );
    return inter.copyWith(
      headlineMedium: inter.headlineMedium?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: primary,
      ),
      titleLarge: inter.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: primary,
      ),
      titleMedium: inter.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      bodyLarge: inter.bodyLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: primary,
      ),
      bodyMedium: inter.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: muted,
      ),
      bodySmall: inter.bodySmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: muted,
      ),
    );
  }

  static ThemeData get lightTheme {
    final colorScheme = const ColorScheme.light(
      primary: AppTokens.primary,
      onPrimary: Colors.white,
      primaryContainer: AppTokens.primaryContainer,
      onPrimaryContainer: AppTokens.primaryDark,
      secondary: AppTokens.found,
      onSecondary: Colors.white,
      error: AppTokens.danger,
      onError: Colors.white,
      surface: AppTokens.surfaceLight,
      onSurface: AppTokens.textPrimaryLight,
      onSurfaceVariant: AppTokens.textMutedLight,
      outline: AppTokens.borderLight,
      surfaceContainerHighest: AppTokens.segmentedBgLight,
    );

    final textTheme = _buildTextTheme(
      ThemeData.light().textTheme,
      AppTokens.textPrimaryLight,
      AppTokens.textMutedLight,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppTokens.backgroundLight,
      canvasColor: AppTokens.backgroundLight,
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: AppTokens.surfaceLight,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.cardRadius),
          side: const BorderSide(color: AppTokens.borderLight),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppTokens.backgroundLight,
        foregroundColor: AppTokens.textPrimaryLight,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 76,
        backgroundColor: AppTokens.surfaceLight,
        indicatorColor: AppTokens.primaryContainer,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.bodySmall?.copyWith(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? AppTokens.primary : AppTokens.textMutedLight,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppTokens.primary : AppTokens.textMutedLight,
            size: 22,
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTokens.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(AppTokens.minTouchTarget, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.buttonRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(AppTokens.minTouchTarget, 48),
          side: const BorderSide(color: AppTokens.borderLight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.buttonRadius),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => Colors.white,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppTokens.primary
              : AppTokens.borderLight,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppTokens.borderLight,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static ThemeData get darkTheme {
    final colorScheme = const ColorScheme.dark(
      primary: AppTokens.primary,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFF2E2366),
      onPrimaryContainer: Color(0xFFE9E4FB),
      secondary: AppTokens.found,
      onSecondary: Colors.white,
      error: Color(0xFFF2B8B5),
      onError: Color(0xFF601410),
      surface: AppTokens.surfaceDark,
      onSurface: AppTokens.textPrimaryDark,
      onSurfaceVariant: AppTokens.textMutedDark,
      outline: AppTokens.borderDark,
      surfaceContainerHighest: AppTokens.segmentedBgDark,
    );

    final textTheme = _buildTextTheme(
      ThemeData.dark().textTheme,
      AppTokens.textPrimaryDark,
      AppTokens.textMutedDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppTokens.backgroundDark,
      canvasColor: AppTokens.backgroundDark,
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: AppTokens.surfaceDark,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.cardRadius),
          side: const BorderSide(color: AppTokens.borderDark),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppTokens.backgroundDark,
        foregroundColor: AppTokens.textPrimaryDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 76,
        backgroundColor: AppTokens.surfaceDark,
        indicatorColor: colorScheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.bodySmall?.copyWith(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected
                ? colorScheme.onPrimaryContainer
                : AppTokens.textMutedDark,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? colorScheme.onPrimaryContainer
                : AppTokens.textMutedDark,
            size: 22,
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTokens.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(AppTokens.minTouchTarget, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.buttonRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(AppTokens.minTouchTarget, 48),
          side: const BorderSide(color: AppTokens.borderDark),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.buttonRadius),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppTokens.primary
              : AppTokens.borderDark,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppTokens.borderDark,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
