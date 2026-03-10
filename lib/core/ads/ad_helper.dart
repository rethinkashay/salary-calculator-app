// ============================================================================
// ad_helper.dart — Ad Unit ID Registry
// ============================================================================
// Single source of truth for all AdMob ad unit IDs.
//
// Current state: Using Google-provided TEST ad unit IDs.
// Before release: Replace with real IDs from your AdMob dashboard.
//
// IMPORTANT: Test IDs will NEVER generate real revenue. They exist solely
// to verify ad integration without risking an AdMob policy violation.
// ============================================================================

import 'dart:io';

/// Centralized access to AdMob ad unit IDs.
///
/// Usage:
/// ```dart
/// final bannerId = AdHelper.bannerAdUnitId;
/// final interstitialId = AdHelper.interstitialAdUnitId;
/// ```
///
/// To swap in production IDs, update ONLY this class.
abstract final class AdHelper {
  // ── Banner Ad ─────────────────────────────────────────────────────────
  // Displayed at the bottom of Dashboard and Result screens.
  // Uses an adaptive banner that auto-sizes to the device width.

  /// Banner ad unit ID (test ID for development).
  static String get bannerAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/6300978111';
    } else if (Platform.isIOS) {
      // iOS test banner — swap with real ID for App Store builds.
      return 'ca-app-pub-3940256099942544/2934735716';
    }
    throw UnsupportedError('Unsupported platform for AdMob');
  }

  // ── Interstitial Ad ───────────────────────────────────────────────────
  // Full-screen ad shown after every Nth calculation (frequency-capped).

  /// Interstitial ad unit ID (test ID for development).
  static String get interstitialAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/1033173712';
    } else if (Platform.isIOS) {
      // iOS test interstitial — swap with real ID for App Store builds.
      return 'ca-app-pub-3940256099942544/4411468910';
    }
    throw UnsupportedError('Unsupported platform for AdMob');
  }
}
