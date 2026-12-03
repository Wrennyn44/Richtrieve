import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary: Deep Indigo (#4F46E5) - Trustworthy, tech-forward
  static const Color primary = Color(0xFF4F46E5);
  static const Color primaryDark = Color(0xFF4338CA);
  static const Color primaryLight = Color(0xFFEEF2FF);

  // Semantics
  // "Lost" Semantic: Coral Red (#EF4444) - Urgent, draws the eye
  static const Color lost = Color(0xFFEF4444);
  static const Color lostBg = Color(0xFFFEF2F2);

  // "Found" Semantic: Emerald Green (#10B981) - Safe, resolved, success
  static const Color found = Color(0xFF10B981);
  static const Color foundBg = Color(0xFFECFDF5);

  // Background & Surfaces
  // Backgrounds: Off-White (#F9FAFB) - Reduces eye strain; soft pop for cards
  static const Color background = Color(0xFFF9FAFB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF3F4F6);

  // Glassmorphism palette
  static const Color deepNavy = Color(0xFF0F172A);
  static const Color glassDark = Color(0xFF1E293B);
  static const Color glass = Color(0x33FFFFFF);
  static const Color glassStrong = Color(0x66FFFFFF);
  static const Color lavenderGlow = Color(0xFF8B5CF6);
  static const Color blueGlow = Color(0xFF3B82F6);

  // Typography & Text (Visual Accessibility: minimum 4.5:1 contrast)
  static const Color textPrimary = Color(0xFF111827); // High contrast dark charcoal
  static const Color textSecondary = Color(0xFF4B5563); // Meets 4.5:1 on white
  static const Color textMuted = Color(0xFF6B7280);

  // Borders & Accents
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderFocus = Color(0xFF6366F1);

  // Constants
  static const double cardRadius = 16.0;
  static const double buttonRadius = 16.0;
}
