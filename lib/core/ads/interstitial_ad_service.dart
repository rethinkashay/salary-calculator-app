// ============================================================================
// interstitial_ad_service.dart — Frequency-Capped Interstitial Ads
// ============================================================================
// Manages interstitial ad lifecycle with a configurable frequency cap.
// Default: shows an ad every 3rd calculation (not every time).
//
// Architecture:
//   • Singleton service exposed via Riverpod provider.
//   • Pre-loads the next ad immediately after one is shown or dismissed.
//   • All AdMob calls are wrapped in try/catch — ad failure never crashes
//     the app or blocks the user.
//   • The service is completely isolated from business logic; the tax
//     controller simply calls `maybeShowAd()` after a successful calc.
//
// Flow:
//   1. App starts → service pre-loads an interstitial.
//   2. User taps "Calculate" → controller calls `maybeShowAd()`.
//   3. Service increments counter. If counter hits threshold AND an ad
//      is ready, it shows the ad. Otherwise, it's a no-op.
//   4. After the ad is shown/dismissed, the next ad is pre-loaded.
// ============================================================================

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_helper.dart';

// ────────────────────────────────────────────────────────────────────────────
// Riverpod Provider
// ────────────────────────────────────────────────────────────────────────────

/// Exposes the [InterstitialAdService] as a singleton throughout the app.
///
/// Usage:
/// ```dart
/// ref.read(interstitialAdServiceProvider).maybeShowAd();
/// ```
final interstitialAdServiceProvider = Provider<InterstitialAdService>((ref) {
  final service = InterstitialAdService();
  // Pre-load the first interstitial as soon as the provider is created.
  service.preload();
  // Dispose the ad when the provider is disposed (app shutdown).
  ref.onDispose(() => service.dispose());
  return service;
});

// ────────────────────────────────────────────────────────────────────────────
// Service
// ────────────────────────────────────────────────────────────────────────────

class InterstitialAdService {
  /// How often to show an interstitial.
  ///
  /// A value of 3 means: show on every 3rd call to [maybeShowAd].
  /// The first two calls are free; the third triggers the ad.
  static const int _showEveryNth = 3;

  InterstitialAd? _interstitialAd;
  bool _isAdReady = false;
  int _calcCounter = 0;

  // ── Pre-loading ─────────────────────────────────────────────────────────

  /// Loads an interstitial ad in the background.
  ///
  /// Safe to call at any time. If an ad is already loaded or currently
  /// loading, this is a no-op.
  void preload() {
    if (_isAdReady || _interstitialAd != null) return;

    try {
      InterstitialAd.load(
        adUnitId: AdHelper.interstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (InterstitialAd ad) {
            _interstitialAd = ad;
            _isAdReady = true;
            debugPrint('InterstitialAd pre-loaded successfully.');
          },
          onAdFailedToLoad: (LoadAdError error) {
            // Network may be unavailable (offline-first app).
            // This is expected and NOT an error condition.
            _interstitialAd = null;
            _isAdReady = false;
            debugPrint('InterstitialAd failed to pre-load: ${error.message}');
          },
        ),
      );
    } catch (e) {
      debugPrint('InterstitialAd preload exception: $e');
      _isAdReady = false;
    }
  }

  // ── Showing ─────────────────────────────────────────────────────────────

  /// Called after each successful tax calculation.
  ///
  /// Increments the internal counter. On every [_showEveryNth] call,
  /// shows the pre-loaded interstitial (if available). If no ad is ready,
  /// the call is silently skipped — the user is never blocked.
  ///
  /// Returns `true` if an ad was shown, `false` otherwise.
  bool maybeShowAd() {
    _calcCounter++;

    if (_calcCounter % _showEveryNth != 0) {
      // Not time to show yet — ensure next ad is pre-loaded.
      if (!_isAdReady) preload();
      return false;
    }

    if (!_isAdReady || _interstitialAd == null) {
      // Time to show but no ad available — skip and try to pre-load.
      debugPrint('InterstitialAd: due to show but not ready, skipping.');
      preload();
      return false;
    }

    try {
      // Set up lifecycle callbacks before showing.
      _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (InterstitialAd ad) {
          // User closed the ad — clean up and pre-load the next one.
          ad.dispose();
          _interstitialAd = null;
          _isAdReady = false;
          preload();
        },
        onAdFailedToShowFullScreenContent: (InterstitialAd ad, AdError error) {
          // Ad couldn't be displayed — dispose and retry.
          debugPrint('InterstitialAd failed to show: ${error.message}');
          ad.dispose();
          _interstitialAd = null;
          _isAdReady = false;
          preload();
        },
      );

      _interstitialAd!.show();
      return true;
    } catch (e) {
      // Catch-all safety net.
      debugPrint('InterstitialAd show exception: $e');
      _interstitialAd?.dispose();
      _interstitialAd = null;
      _isAdReady = false;
      preload();
      return false;
    }
  }

  // ── Cleanup ─────────────────────────────────────────────────────────────

  /// Disposes the current ad. Call when the service is being torn down.
  void dispose() {
    _interstitialAd?.dispose();
    _interstitialAd = null;
    _isAdReady = false;
  }

  /// Resets the calculation counter. Useful for testing.
  @visibleForTesting
  void resetCounter() {
    _calcCounter = 0;
  }
}
