// ============================================================================
// tax_result_screen.dart — Tax Breakdown & Visualization
// ============================================================================
// Displays the computed SalaryBreakdown with:
//   1. A hero donut chart (take-home vs tax)
//   2. Key figures (monthly take-home, annual tax, effective rate)
//   3. Detailed slab-by-slab breakdown list
//
// All data is read from taxControllerProvider — zero local computation.
// ============================================================================

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ads/banner_ad_widget.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/util/review_helper.dart';
import '../../../domain/entities/salary_breakdown.dart';
import '../../../domain/usecases/calculate_tax_usecase.dart';
import '../../charts/presentation/salary_pie_chart.dart';
import 'tax_controller.dart';

class TaxResultScreen extends ConsumerWidget {
  const TaxResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(taxResultProvider);

    // Guard: if there's no result (e.g., direct URL navigation), show empty.
    if (result == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Results')),
        body: const Center(
          child: Text('No calculation available.\nGo back and enter your CTC.'),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = screenWidth > 600 ? screenWidth * 0.12 : 20.0;

    return Scaffold(
      // ── App Bar ──────────────────────────────────────────────────────────
      appBar: AppBar(
        title: const Text('Tax Breakdown'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'New Calculation',
            onPressed: () {
              ref.read(taxControllerProvider.notifier).reset();
              Navigator.of(context).pop();
            },
          ),
        ],
      ),

      // Banner ad pinned to the bottom — collapses if no ad loads.
      bottomNavigationBar: const BannerAdWidget(),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPad,
            vertical: 20,
          ),
          child: Column(
            children: [
              // ── Monthly Take-Home Hero ───────────────────────────────────
              _MonthlyHeroCard(result: result, isDark: isDark),
              const SizedBox(height: 20),

              // ── Donut Chart Section ──────────────────────────────────────
              _ChartSection(result: result, isDark: isDark),
              const SizedBox(height: 20),

              // ── Quick Stats Row ──────────────────────────────────────────
              _QuickStatsRow(result: result, isDark: isDark),
              const SizedBox(height: 20),

              // ── Slab-by-Slab Breakdown ───────────────────────────────────
              _SlabBreakdownCard(result: result, isDark: isDark),
              const SizedBox(height: 20),

              // ── Detailed Breakdown ───────────────────────────────────────
              _DetailedBreakdownCard(result: result, isDark: isDark),
              const SizedBox(height: 32),

              // Invisible widget that triggers the in-app review prompt
              // after the user has seen their results. Fires once per
              // mount via a post-frame callback — zero visual footprint.
              const _ReviewPromptTrigger(),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// PRIVATE SUB-WIDGETS
// ════════════════════════════════════════════════════════════════════════════

/// Large hero card showing the monthly take-home figure.
class _MonthlyHeroCard extends StatelessWidget {
  final SalaryBreakdown result;
  final bool isDark;

  const _MonthlyHeroCard({required this.result, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryGreen, Color(0xFF16A34A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGreen.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Monthly Take-Home',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '\u20B9${_formatIndian(result.monthlyTakeHome.round())}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              result.rebateApplied
                  ? 'Zero Tax (Section 87A Rebate)'
                  : 'Effective Rate: ${result.effectiveTaxRate.toStringAsFixed(1)}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Section containing the donut chart and legend items.
class _ChartSection extends StatelessWidget {
  final SalaryBreakdown result;
  final bool isDark;

  const _ChartSection({required this.result, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.dark.surface : AppColors.light.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.dark.border : AppColors.light.border,
        ),
      ),
      child: Column(
        children: [
          Text(
            'Salary Distribution',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 16),

          // Donut chart
          Center(
            child: SalaryPieChart(
              takeHome: result.netAnnualIncome,
              totalTax: result.totalTax,
              effectiveRate: result.effectiveTaxRate,
              size: 200,
            ),
          ),
          const SizedBox(height: 20),

          // Legend
          ChartLegendItem(
            color: AppColors.primaryGreenLight,
            label: 'Take-Home Salary',
            amount: '\u20B9${_formatIndian(result.netAnnualIncome.round())}',
          ),
          const Divider(height: 16),
          ChartLegendItem(
            color: AppColors.error,
            label: 'Total Tax + Cess',
            amount: '\u20B9${_formatIndian(result.totalTax.round())}',
          ),
        ],
      ),
    );
  }
}

/// Row of three quick-stat mini cards.
class _QuickStatsRow extends StatelessWidget {
  final SalaryBreakdown result;
  final bool isDark;

  const _QuickStatsRow({required this.result, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatMiniCard(
            label: 'Gross Salary',
            value: '\u20B9${_formatCompact(result.grossSalary)}',
            icon: Icons.account_balance_rounded,
            color: AppColors.accentBlue,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatMiniCard(
            label: 'Total Tax',
            value: '\u20B9${_formatCompact(result.totalTax)}',
            icon: Icons.receipt_long_rounded,
            color: AppColors.error,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatMiniCard(
            label: 'Marginal',
            value: '${result.marginalRate.toStringAsFixed(0)}%',
            icon: Icons.trending_up_rounded,
            color: AppColors.accentGold,
            isDark: isDark,
          ),
        ),
      ],
    );
  }
}

class _StatMiniCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool isDark;

  const _StatMiniCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.dark.surface : AppColors.light.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.dark.border : AppColors.light.border,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: isDark
                  ? AppColors.dark.textSecondary
                  : AppColors.light.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Card displaying the slab-by-slab tax computation.
class _SlabBreakdownCard extends StatelessWidget {
  final SalaryBreakdown result;
  final bool isDark;

  const _SlabBreakdownCard({required this.result, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final slabs = TaxConstants.slabs;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.dark.surface : AppColors.light.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.dark.border : AppColors.light.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.layers_rounded,
                size: 20,
                color: AppColors.primaryGreen,
              ),
              const SizedBox(width: 8),
              Text(
                'Slab-wise Breakdown',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Table header
          _SlabRow(
            range: 'Income Slab',
            rate: 'Rate',
            tax: 'Tax',
            isHeader: true,
            isDark: isDark,
          ),
          const Divider(height: 8),

          // Slab rows
          for (int i = 0; i < slabs.length; i++)
            _buildSlabRow(context, slabs[i], i == slabs.length - 1),

          if (result.taxBeforeRebate > 0) ...[
            const Divider(height: 16),
            _SlabRow(
              range: 'Tax Before Cess',
              rate: '',
              tax: '\u20B9${_formatIndian(result.taxAfterRebate.round())}',
              isHeader: false,
              isDark: isDark,
              isBold: true,
            ),
          ],

          // Rebate indicator
          if (result.rebateApplied) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primaryGreenTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.celebration_rounded,
                      size: 18, color: AppColors.primaryGreen),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Section 87A Rebate applied — Zero Tax!',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSlabRow(BuildContext context, TaxSlab slab, bool isLast) {
    final taxableIncome = result.taxableIncome;

    // How much of taxable income falls in this slab.
    double taxableInSlab = 0;
    if (taxableIncome > slab.lowerLimit) {
      taxableInSlab =
          math.min(taxableIncome, slab.upperLimit) - slab.lowerLimit;
    }

    final taxInSlab = taxableInSlab * slab.rate;
    final isActive = taxableInSlab > 0;

    // Format the range label
    String rangeLabel;
    if (isLast) {
      rangeLabel = 'Above ${_formatCompact(slab.lowerLimit)}';
    } else {
      rangeLabel =
          '${_formatCompact(slab.lowerLimit)} - ${_formatCompact(slab.upperLimit)}';
    }

    return Opacity(
      opacity: isActive ? 1.0 : 0.4,
      child: _SlabRow(
        range: rangeLabel,
        rate: slab.rateLabel,
        tax: isActive ? '\u20B9${_formatIndian(taxInSlab.round())}' : '-',
        isHeader: false,
        isDark: isDark,
      ),
    );
  }
}

/// A single row in the slab breakdown table.
class _SlabRow extends StatelessWidget {
  final String range;
  final String rate;
  final String tax;
  final bool isHeader;
  final bool isDark;
  final bool isBold;

  const _SlabRow({
    required this.range,
    required this.rate,
    required this.tax,
    required this.isHeader,
    required this.isDark,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: isHeader ? 12 : 13,
      fontWeight:
          isHeader || isBold ? FontWeight.w700 : FontWeight.w500,
      color: isHeader
          ? (isDark ? AppColors.dark.textMuted : AppColors.light.textMuted)
          : (isDark ? AppColors.dark.textPrimary : AppColors.light.textPrimary),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(flex: 5, child: Text(range, style: style)),
          Expanded(
            flex: 2,
            child: Text(rate, style: style, textAlign: TextAlign.center),
          ),
          Expanded(
            flex: 3,
            child: Text(tax, style: style, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

/// Detailed numerical breakdown card (all line items).
class _DetailedBreakdownCard extends StatelessWidget {
  final SalaryBreakdown result;
  final bool isDark;

  const _DetailedBreakdownCard({
    required this.result,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.dark.surface : AppColors.light.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.dark.border : AppColors.light.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.receipt_rounded,
                  size: 20, color: AppColors.primaryGreen),
              const SizedBox(width: 8),
              Text(
                'Detailed Breakdown',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _LineItem(label: 'Annual CTC', value: result.annualCtc, isDark: isDark),
          _LineItem(
            label: 'Standard Deduction',
            value: result.standardDeduction,
            isDark: isDark,
            isDeduction: true,
          ),
          const Divider(height: 20),
          _LineItem(
            label: 'Taxable Income',
            value: result.taxableIncome,
            isDark: isDark,
            isBold: true,
          ),
          const Divider(height: 20),
          _LineItem(
            label: 'Income Tax',
            value: result.taxAfterRebate,
            isDark: isDark,
          ),
          _LineItem(
            label: 'Health & Education Cess (4%)',
            value: result.healthAndEducationCess,
            isDark: isDark,
          ),
          const Divider(height: 20),
          _LineItem(
            label: 'Total Tax Liability',
            value: result.totalTax,
            isDark: isDark,
            isBold: true,
            valueColor: result.totalTax > 0 ? AppColors.error : null,
          ),
          const SizedBox(height: 8),
          _LineItem(
            label: 'Net Annual Income',
            value: result.netAnnualIncome,
            isDark: isDark,
            isBold: true,
            valueColor: AppColors.primaryGreenLight,
          ),
          _LineItem(
            label: 'Monthly Take-Home',
            value: result.monthlyTakeHome,
            isDark: isDark,
            isBold: true,
            valueColor: AppColors.primaryGreenLight,
          ),
        ],
      ),
    );
  }
}

/// A single line item in the detailed breakdown.
class _LineItem extends StatelessWidget {
  final String label;
  final double value;
  final bool isDark;
  final bool isBold;
  final bool isDeduction;
  final Color? valueColor;

  const _LineItem({
    required this.label,
    required this.value,
    required this.isDark,
    this.isBold = false,
    this.isDeduction = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
                color: isDark
                    ? AppColors.dark.textPrimary
                    : AppColors.light.textPrimary,
              ),
            ),
          ),
          Text(
            '${isDeduction ? "- " : ""}\u20B9${_formatIndian(value.round())}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              color: valueColor ??
                  (isDark
                      ? AppColors.dark.textPrimary
                      : AppColors.light.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// Review Prompt Trigger
// ════════════════════════════════════════════════════════════════════════════

/// Invisible widget that fires the in-app review prompt once after the
/// result screen has rendered. Uses a post-frame callback so it never
/// blocks the initial build.
class _ReviewPromptTrigger extends StatefulWidget {
  const _ReviewPromptTrigger();

  @override
  State<_ReviewPromptTrigger> createState() => _ReviewPromptTriggerState();
}

class _ReviewPromptTriggerState extends State<_ReviewPromptTrigger> {
  @override
  void initState() {
    super.initState();
    // Wait for the result screen to fully render, then check eligibility.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ReviewHelper.promptIfEligible();
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

// ════════════════════════════════════════════════════════════════════════════
// Formatting Helpers (Screen-local)
// ════════════════════════════════════════════════════════════════════════════

/// Formats a number in Indian notation (e.g., 12,50,000).
String _formatIndian(int value) {
  if (value < 0) return '-${_formatIndian(-value)}';
  final str = value.toString();
  if (str.length <= 3) return str;

  final last3 = str.substring(str.length - 3);
  var rest = str.substring(0, str.length - 3);

  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);

  return '${groups.join(',')},${last3}';
}

/// Compact format: 3L, 7L, 10L, 15L etc.
String _formatCompact(double value) {
  if (value >= 10000000) return '${(value / 10000000).toStringAsFixed(1)}Cr';
  if (value >= 100000) return '${(value / 100000).toStringAsFixed(1)}L';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(0)}K';
  return value.toStringAsFixed(0);
}
