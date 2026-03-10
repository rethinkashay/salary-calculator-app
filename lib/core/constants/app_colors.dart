// ============================================================================
// app_colors.dart — Financial Theme Color Palette
// ============================================================================
// A modern, high-contrast color system designed for financial applications.
// Uses deep greens (trust/money), clean whites, and a full dark-mode palette.
//
// Usage:  AppColors.primaryGreen  /  AppColors.dark.surface
// ============================================================================

import 'package:flutter/material.dart';

/// Centralized color constants for the entire application.
///
/// Organized into three groups:
///   1. Brand / Primary colors (used across both themes)
///   2. Light-mode semantic colors
///   3. Dark-mode semantic colors
abstract final class AppColors {
  // --------------------------------------------------------------------------
  // 1. BRAND / PRIMARY PALETTE
  // --------------------------------------------------------------------------

  /// Deep financial green — conveys trust, stability, money.
  static const Color primaryGreen = Color(0xFF0A6847);

  /// Lighter green for hover states, chips, and highlights.
  static const Color primaryGreenLight = Color(0xFF16A34A);

  /// Very subtle green tint for backgrounds and cards.
  static const Color primaryGreenTint = Color(0xFFDCFCE7);

  /// Accent gold — used sparingly for CTAs and important highlights.
  static const Color accentGold = Color(0xFFF59E0B);

  /// Accent blue — links, informational badges, secondary actions.
  static const Color accentBlue = Color(0xFF2563EB);

  /// Semantic: success / positive values.
  static const Color success = Color(0xFF16A34A);

  /// Semantic: warning / caution.
  static const Color warning = Color(0xFFF59E0B);

  /// Semantic: error / negative values / tax due.
  static const Color error = Color(0xFFDC2626);

  /// Semantic: neutral info.
  static const Color info = Color(0xFF2563EB);

  // --------------------------------------------------------------------------
  // 2. LIGHT MODE
  // --------------------------------------------------------------------------
  static const _LightColors light = _LightColors();

  // --------------------------------------------------------------------------
  // 3. DARK MODE
  // --------------------------------------------------------------------------
  static const _DarkColors dark = _DarkColors();
}

/// Light-mode semantic surface & text colors.
class _LightColors {
  const _LightColors();

  /// Page scaffold background.
  Color get scaffold => const Color(0xFFF8FAF9);

  /// Card / elevated surface background.
  Color get surface => const Color(0xFFFFFFFF);

  /// Dividers and thin borders.
  Color get border => const Color(0xFFE2E8F0);

  /// Primary text — headings, body.
  Color get textPrimary => const Color(0xFF0F172A);

  /// Secondary text — labels, captions.
  Color get textSecondary => const Color(0xFF64748B);

  /// Muted / disabled text.
  Color get textMuted => const Color(0xFF94A3B8);

  /// Input field background.
  Color get inputFill => const Color(0xFFF1F5F9);
}

/// Dark-mode semantic surface & text colors.
class _DarkColors {
  const _DarkColors();

  /// Page scaffold background — true dark, not pure black.
  Color get scaffold => const Color(0xFF0F1117);

  /// Card / elevated surface background.
  Color get surface => const Color(0xFF1A1D27);

  /// Dividers and thin borders.
  Color get border => const Color(0xFF2D3142);

  /// Primary text — headings, body.
  Color get textPrimary => const Color(0xFFF1F5F9);

  /// Secondary text — labels, captions.
  Color get textSecondary => const Color(0xFF94A3B8);

  /// Muted / disabled text.
  Color get textMuted => const Color(0xFF64748B);

  /// Input field background.
  Color get inputFill => const Color(0xFF232636);
}
