// ============================================================================
// review_helper.dart — Smart In-App Review Prompt
// ============================================================================
// Orchestrates the Google Play In-App Review API with safeguards:
//
//   1. COUNTER-GATED: Only prompts after the user has completed at least
//      3 successful tax calculations (proven value → higher ratings).
//   2. ONE-SHOT: Never prompts more than once per install. Google's API
//      enforces its own quotas, but we add a local flag to be extra safe.
//   3. NON-INTRUSIVE: Called from the result screen AFTER the user has
//      seen their breakdown — never during data entry.
//   4. FAIL-SAFE: All calls are wrapped in try/catch. If the review flow
//      fails (unsupported device, Play Store unavailable), it's a silent
//      no-op — the user is never aware.
//
// Persistence: Uses a dedicated lightweight Hive box ('app_review')
// to track calculation count and prompted status across sessions.
// ============================================================================

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:in_app_review/in_app_review.dart';

/// Hive box and key constants for review tracking.
abstract final class _ReviewKeys {
  static const String boxName = 'app_review';
  static const String calcCount = 'calc_count';
  static const String hasPrompted = 'has_prompted';
}

/// Manages the in-app review prompt lifecycle.
///
/// Usage:
/// ```dart
/// // At app startup (in HiveHelper.init or main.dart):
/// await ReviewHelper.init();
///
/// // After each successful calculation:
/// ReviewHelper.recordCalculation();
///
/// // On the result screen (post-frame callback):
/// ReviewHelper.promptIfEligible();
/// ```
abstract final class ReviewHelper {
  /// Minimum number of successful calculations before prompting.
  static const int _requiredCalcCount = 3;

  static Box? _box;

  // ── Initialization ──────────────────────────────────────────────────────

  /// Opens the review tracking Hive box.
  ///
  /// Call once during app startup (after `Hive.initFlutter()`).
  /// Safe to call multiple times — idempotent.
  static Future<void> init() async {
    try {
      if (_box != null && _box!.isOpen) return;
      _box = await Hive.openBox(_ReviewKeys.boxName);
    } catch (e) {
      debugPrint('ReviewHelper.init failed: $e');
    }
  }

  // ── Tracking ────────────────────────────────────────────────────────────

  /// Increments the successful calculation counter.
  ///
  /// Call this after every successful tax computation (i.e., when
  /// `TaxController.calculate()` returns `true`).
  static void recordCalculation() {
    try {
      if (_box == null || !_box!.isOpen) return;
      final current = _box!.get(_ReviewKeys.calcCount, defaultValue: 0) as int;
      _box!.put(_ReviewKeys.calcCount, current + 1);
    } catch (e) {
      debugPrint('ReviewHelper.recordCalculation failed: $e');
    }
  }

  /// Current calculation count (for debugging / analytics).
  static int get calculationCount {
    try {
      if (_box == null || !_box!.isOpen) return 0;
      return _box!.get(_ReviewKeys.calcCount, defaultValue: 0) as int;
    } catch (_) {
      return 0;
    }
  }

  /// Whether we've already prompted the user for a review.
  static bool get hasPrompted {
    try {
      if (_box == null || !_box!.isOpen) return false;
      return _box!.get(_ReviewKeys.hasPrompted, defaultValue: false) as bool;
    } catch (_) {
      return false;
    }
  }

  // ── Prompting ───────────────────────────────────────────────────────────

  /// Shows the native in-app review dialog IF all conditions are met:
  ///   1. User has completed >= [_requiredCalcCount] calculations.
  ///   2. We haven't already prompted during this install.
  ///   3. The device supports the In-App Review API.
  ///
  /// Call this on the result screen, ideally in a `WidgetsBinding
  /// .instance.addPostFrameCallback` so it doesn't block the
  /// initial render.
  ///
  /// Returns `true` if the review dialog was triggered, `false` otherwise.
  static Future<bool> promptIfEligible() async {
    try {
      if (_box == null || !_box!.isOpen) return false;

      // ── Gate 1: Enough calculations? ──────────────────────────────
      final count =
          _box!.get(_ReviewKeys.calcCount, defaultValue: 0) as int;
      if (count < _requiredCalcCount) return false;

      // ── Gate 2: Already prompted? ─────────────────────────────────
      final prompted =
          _box!.get(_ReviewKeys.hasPrompted, defaultValue: false) as bool;
      if (prompted) return false;

      // ── Gate 3: Device supports In-App Review? ────────────────────
      final inAppReview = InAppReview.instance;
      final isAvailable = await inAppReview.isAvailable();
      if (!isAvailable) {
        debugPrint('ReviewHelper: In-App Review not available on this device.');
        return false;
      }

      // ── All gates passed — request review ─────────────────────────
      await inAppReview.requestReview();

      // Mark as prompted so we never ask again.
      // Note: Google's API may silently suppress the dialog even after
      // requestReview() is called (quota exhausted, etc.). We still
      // mark it to avoid repeated invisible calls.
      await _box!.put(_ReviewKeys.hasPrompted, true);

      debugPrint('ReviewHelper: In-App Review dialog requested.');
      return true;
    } catch (e) {
      // Catch absolutely everything — review failure must never
      // affect the user experience.
      debugPrint('ReviewHelper.promptIfEligible failed: $e');
      return false;
    }
  }

  /// Resets all review tracking. For testing/debugging only.
  @visibleForTesting
  static Future<void> reset() async {
    try {
      if (_box != null && _box!.isOpen) {
        await _box!.clear();
      }
    } catch (e) {
      debugPrint('ReviewHelper.reset failed: $e');
    }
  }
}
