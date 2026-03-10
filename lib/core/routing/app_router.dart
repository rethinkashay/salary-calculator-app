// ============================================================================
// app_router.dart — Declarative Routing with GoRouter
// ============================================================================
// All application routes are defined here in one place.
//
// Routes:
//   /welcome         → WelcomeScreen   (first-launch onboarding)
//   /                → DashboardScreen  (home)
//   /tax-calculator  → TaxInputScreen   (CTC input form)
//   /tax-result      → TaxResultScreen  (breakdown + charts)
// ============================================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/dashboard/dashboard_screen.dart';
import '../../features/onboarding/welcome_screen.dart';
import '../../features/tax_calculator/presentation/tax_input_screen.dart';
import '../../features/tax_calculator/presentation/tax_result_screen.dart';
import '../storage/hive_helper.dart';

/// Named route paths — use these instead of raw strings to avoid typos.
abstract final class RoutePaths {
  static const String welcome = '/welcome';
  static const String dashboard = '/';
  static const String taxCalculator = '/tax-calculator';
  static const String taxResult = '/tax-result';
}

/// The single GoRouter instance for the entire app.
///
/// [initialLocation] is resolved synchronously from Hive (which is already
/// initialized in main.dart before runApp), so the user lands on the correct
/// screen without any visible redirect flicker.
final GoRouter appRouter = GoRouter(
  initialLocation:
      HiveHelper.hasSeenOnboarding ? RoutePaths.dashboard : RoutePaths.welcome,
  debugLogDiagnostics: false,

  routes: <RouteBase>[
    // ── Welcome / Onboarding (first launch only) ──────────────────────
    GoRoute(
      path: RoutePaths.welcome,
      name: 'welcome',
      builder: (BuildContext context, GoRouterState state) {
        return const WelcomeScreen();
      },
    ),

    // ── Dashboard (Home) ──────────────────────────────────────────────
    GoRoute(
      path: RoutePaths.dashboard,
      name: 'dashboard',
      builder: (BuildContext context, GoRouterState state) {
        return const DashboardScreen();
      },
    ),

    // ── Tax Calculator Input ──────────────────────────────────────────
    GoRoute(
      path: RoutePaths.taxCalculator,
      name: 'taxCalculator',
      builder: (BuildContext context, GoRouterState state) {
        return const TaxInputScreen();
      },
    ),

    // ── Tax Result & Visualization ────────────────────────────────────
    GoRoute(
      path: RoutePaths.taxResult,
      name: 'taxResult',
      builder: (BuildContext context, GoRouterState state) {
        return const TaxResultScreen();
      },
    ),
  ],

  // Global error page.
  errorBuilder: (BuildContext context, GoRouterState state) {
    return Scaffold(
      body: Center(
        child: Text(
          '404 — Page not found\n${state.uri}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  },
);
