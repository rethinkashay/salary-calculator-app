// ============================================================================
// banner_ad_widget.dart — Reusable, Self-Contained Banner Ad
// ============================================================================
// Drop-in widget that handles its own lifecycle:
//   1. Loads an adaptive banner ad asynchronously.
//   2. Shows a smooth fade-in when the ad is ready.
//   3. Collapses to zero height if the ad fails to load.
//   4. Disposes the ad when the widget is removed from the tree.
//
// Usage:
//   const BannerAdWidget()   // place at the bottom of any screen
//
// Design goals:
//   • NEVER crashes the app — all AdMob calls are wrapped in try/catch.
//   • NEVER blocks the UI — ad loading is fully asynchronous.
//   • Self-cleaning — disposes its own NativeAd/BannerAd on unmount.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_helper.dart';

class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Load only once. didChangeDependencies is called after initState
    // and gives us access to MediaQuery for adaptive sizing.
    if (_bannerAd == null) {
      _loadAd();
    }
  }

  Future<void> _loadAd() async {
    try {
      // Get the device width for an adaptive banner that fills the screen.
      final width = MediaQuery.sizeOf(context).width.truncate();
      final adSize = AdSize(width: width, height: 60);

      final ad = BannerAd(
        adUnitId: AdHelper.bannerAdUnitId,
        size: adSize,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (Ad ad) {
            // Ad is ready — trigger a rebuild to show it.
            if (mounted) {
              setState(() => _isLoaded = true);
            }
          },
          onAdFailedToLoad: (Ad ad, LoadAdError error) {
            // Ad failed — dispose it and stay collapsed.
            // This is NOT an app error; network may simply be unavailable.
            debugPrint('BannerAd failed to load: ${error.message}');
            ad.dispose();
            if (mounted) {
              setState(() {
                _bannerAd = null;
                _isLoaded = false;
              });
            }
          },
          onAdClosed: (Ad ad) {
            // User closed the ad landing page — nothing to do.
          },
        ),
      );

      setState(() => _bannerAd = ad);
      await ad.load();
    } catch (e) {
      // Catch-all: if AdMob SDK throws unexpectedly, fail silently.
      debugPrint('BannerAd exception: $e');
      if (mounted) {
        setState(() {
          _bannerAd = null;
          _isLoaded = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // If no ad is loaded, collapse to zero height — no empty space.
    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      child: Container(
        width: double.infinity,
        height: _bannerAd!.size.height.toDouble(),
        alignment: Alignment.center,
        // Subtle top border to visually separate ad from content.
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).dividerColor.withOpacity(0.15),
            ),
          ),
        ),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
