// ============================================================================
// DashboardScreen — App Home
// ============================================================================
// Landing screen with a quick-action card to launch the tax calculator.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/ads/banner_ad_widget.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routing/app_router.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = screenWidth > 600 ? screenWidth * 0.12 : 20.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Salary Calculator'),
      ),

      // Banner ad pinned to the bottom — collapses if no ad loads.
      bottomNavigationBar: const BannerAdWidget(),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPad,
            vertical: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Welcome Header ───────────────────────────────────────────
              Text(
                'Income Tax\nCalculator India',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'FY 2025-26 (AY 2026-27)',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: isDark
                          ? AppColors.dark.textSecondary
                          : AppColors.light.textSecondary,
                    ),
              ),
              const SizedBox(height: 32),

              // ── CTA Card: Tax Calculator ────────────────────────────────
              _ActionCard(
                icon: Icons.calculate_rounded,
                title: 'Calculate Tax',
                subtitle: 'New Regime 2025 with slab-wise breakdown',
                gradient: const [AppColors.primaryGreen, Color(0xFF16A34A)],
                onTap: () => context.push(RoutePaths.taxCalculator),
              ),
              const SizedBox(height: 16),

              // ── Info Cards Row ──────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _FeatureTile(
                      icon: Icons.shield_outlined,
                      label: '100%\nOffline',
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FeatureTile(
                      icon: Icons.pie_chart_rounded,
                      label: 'Visual\nBreakdown',
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FeatureTile(
                      icon: Icons.history_rounded,
                      label: 'Saved\nHistory',
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // ── Regime Info ──────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.dark.surface
                      : AppColors.light.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color:
                        isDark ? AppColors.dark.border : AppColors.light.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline_rounded,
                            size: 18, color: AppColors.accentBlue),
                        const SizedBox(width: 8),
                        Text(
                          'New Regime Highlights',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _BulletPoint(
                      text: 'Standard Deduction: \u20B975,000',
                      isDark: isDark,
                    ),
                    _BulletPoint(
                      text: 'Zero tax up to \u20B97,75,000 (87A Rebate)',
                      isDark: isDark,
                    ),
                    _BulletPoint(
                      text: '6 progressive slabs from 0% to 30%',
                      isDark: isDark,
                    ),
                    _BulletPoint(
                      text: '4% Health & Education Cess on tax',
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color> gradient;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(18),
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: gradient.first.withOpacity(0.3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white.withOpacity(0.7),
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;

  const _FeatureTile({
    required this.icon,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.dark.surface : AppColors.light.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.dark.border : AppColors.light.border,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, size: 24, color: AppColors.primaryGreen),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.3,
              color: isDark
                  ? AppColors.dark.textSecondary
                  : AppColors.light.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletPoint extends StatelessWidget {
  final String text;
  final bool isDark;

  const _BulletPoint({required this.text, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.primaryGreenLight,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isDark
                    ? AppColors.dark.textPrimary
                    : AppColors.light.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
