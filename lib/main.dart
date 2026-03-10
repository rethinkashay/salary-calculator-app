// ============================================================================
// main.dart — Application Entry Point
// ============================================================================
// Responsibilities:
//   1. Initialize Flutter engine bindings (required before any plugin calls).
//   2. Initialize Hive for offline-first local storage.
//   3. Wrap the app in Riverpod's ProviderScope for global state management.
//   4. Launch MaterialApp.router with GoRouter for declarative navigation.
//
// This file is intentionally thin — all feature logic lives in /features.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'core/constants/app_colors.dart';
import 'core/routing/app_router.dart';
import 'core/storage/hive_helper.dart';

void main() async {
  // Ensure Flutter bindings are ready before calling any async plugins.
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize the Google Mobile Ads SDK.
  // We'll delay initialization or remove it from main to prevent emulator UI lock.
  // MobileAds.instance.initialize();

  // Initialize Hive, register all TypeAdapters, and open required boxes.
  await HiveHelper.init();

  // Launch the app inside Riverpod's ProviderScope so every widget
  // in the tree can read/watch providers without manual wiring.
  runApp(
    const ProviderScope(
      child: SalaryCalculatorApp(),
    ),
  );

  // Initialize the Google Mobile Ads SDK in the background after the
  // Flutter UI engine has started. This prevents the Android splash
  // screen from freezing while waiting for Google Play Services.
  Future.microtask(() => MobileAds.instance.initialize());
}

/// Root application widget.
///
/// Uses [MaterialApp.router] to delegate all navigation to [GoRouter].
/// Theme data is configured here using the [AppColors] palette.
class SalaryCalculatorApp extends StatelessWidget {
  const SalaryCalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      // ── App Identity ─────────────────────────────────────────────────
      title: 'Income Tax & Salary Calculator India 2025',
      debugShowCheckedModeBanner: false,

      // ── Routing ──────────────────────────────────────────────────────
      routerConfig: appRouter,

      // ── Light Theme ──────────────────────────────────────────────────
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorSchemeSeed: AppColors.primaryGreen,
        scaffoldBackgroundColor: AppColors.light.scaffold,
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.primaryGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: AppColors.light.surface,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.light.inputFill,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: AppColors.light.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: AppColors.light.border),
          ),
        ),
      ),

      // ── Dark Theme ───────────────────────────────────────────────────
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: AppColors.primaryGreen,
        scaffoldBackgroundColor: AppColors.dark.scaffold,
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.dark.surface,
          foregroundColor: AppColors.dark.textPrimary,
          elevation: 0,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: AppColors.dark.surface,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.dark.inputFill,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: AppColors.dark.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: AppColors.dark.border),
          ),
        ),
      ),

      // Follow the system's light/dark preference by default.
      themeMode: ThemeMode.system,
    );
  }
}
