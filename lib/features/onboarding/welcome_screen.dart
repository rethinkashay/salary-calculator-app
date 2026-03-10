// ============================================================================
// welcome_screen.dart — First-Launch Onboarding Screen
// ============================================================================
// Shown only once (on the very first app launch). After the user taps
// "Get Started", the `has_seen_onboarding` flag is set in Hive and the
// router navigates to the dashboard. Subsequent launches skip this screen.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/routing/app_router.dart';
import '../../core/storage/hive_helper.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              const SizedBox(height: 16),

              // ── App Logo ──────────────────────────────────────────────
              Image.asset(
                'assets/images/app_logo.png',
                width: 80,
                height: 80,
              ),
              const SizedBox(height: 16),

              // ── Title ─────────────────────────────────────────────────
              Text(
                'Income Tax Calculator India',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryGreen,
                ),
              ),
              const SizedBox(height: 8),

              // ── Subtitle ──────────────────────────────────────────────
              Text(
                'Calculate your tax and take-home salary instantly',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.light.textSecondary,
                ),
              ),
              const SizedBox(height: 24),

              // ── Feature Grid (2x2) ────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _FeatureCard(
                      icon: Icons.wifi_off_rounded,
                      label: '100% Offline',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FeatureCard(
                      icon: Icons.bolt_rounded,
                      label: 'Fast Calculations',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _FeatureCard(
                      icon: Icons.pie_chart_rounded,
                      label: 'Visual Salary Breakdown',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FeatureCard(
                      icon: Icons.lock_rounded,
                      label: 'Secure & Private',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ── Welcome Illustration ──────────────────────────────────
              Expanded(
                child: Image.asset(
                  'assets/images/welcome_illustration.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 24),

              // ── Get Started Button ────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () async {
                    await HiveHelper.setHasSeenOnboarding(true);
                    if (context.mounted) {
                      context.go(RoutePaths.dashboard);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Get Started'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

/// A compact card displaying a feature icon + label for the 2x2 grid.
class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.primaryGreenTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, size: 28, color: AppColors.primaryGreen),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.primaryGreen,
            ),
          ),
        ],
      ),
    );
  }
}
