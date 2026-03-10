// ============================================================================
// salary_pie_chart.dart — Donut Chart (fl_chart)
// ============================================================================
// Elegant donut chart showing the take-home vs tax split.
// Pure presentation widget — receives data via constructor, no direct
// provider access. This makes it reusable across screens.
// ============================================================================

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// A polished donut chart that visualizes salary distribution.
///
/// Shows two segments:
///   1. Take-Home Salary (green)
///   2. Total Tax + Cess (red/coral)
///
/// The center displays the effective tax rate as a percentage.
class SalaryPieChart extends StatefulWidget {
  /// Net annual take-home amount (in INR).
  final double takeHome;

  /// Total tax paid including cess (in INR).
  final double totalTax;

  /// Effective tax rate as a percentage (e.g., 13.91).
  final double effectiveRate;

  /// Diameter of the chart. Defaults to 220.
  final double size;

  const SalaryPieChart({
    super.key,
    required this.takeHome,
    required this.totalTax,
    required this.effectiveRate,
    this.size = 220,
  });

  @override
  State<SalaryPieChart> createState() => _SalaryPieChartState();
}

class _SalaryPieChartState extends State<SalaryPieChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _animation;
  int? _touchedIndex;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final total = widget.takeHome + widget.totalTax;

    // Guard: if CTC is zero, show an empty state.
    if (total <= 0) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: const Center(child: Text('No data')),
      );
    }

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // ── Donut Chart ────────────────────────────────────────────
              PieChart(
                PieChartData(
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      if (!event.isInterestedForInteractions ||
                          response == null ||
                          response.touchedSection == null) {
                        setState(() => _touchedIndex = null);
                        return;
                      }
                      setState(() {
                        _touchedIndex =
                            response.touchedSection!.touchedSectionIndex;
                      });
                    },
                  ),
                  sectionsSpace: 3,
                  centerSpaceRadius: widget.size * 0.28,
                  startDegreeOffset: -90,
                  sections: _buildSections(total),
                  borderData: FlBorderData(show: false),
                ),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              ),

              // ── Center Label ───────────────────────────────────────────
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${widget.effectiveRate.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? AppColors.dark.textPrimary
                          : AppColors.light.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Effective Tax',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isDark
                          ? AppColors.dark.textSecondary
                          : AppColors.light.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  List<PieChartSectionData> _buildSections(double total) {
    final animValue = _animation.value;
    final isTakeHomeTouched = _touchedIndex == 0;
    final isTaxTouched = _touchedIndex == 1;

    return [
      // Segment 1: Take-Home (green)
      PieChartSectionData(
        value: widget.takeHome * animValue,
        color: AppColors.primaryGreenLight,
        radius: isTakeHomeTouched ? 38 : 32,
        title: isTakeHomeTouched
            ? '${(widget.takeHome / total * 100).toStringAsFixed(1)}%'
            : '',
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        titlePositionPercentageOffset: 0.55,
        badgePositionPercentageOffset: 1.0,
      ),

      // Segment 2: Total Tax (red/coral)
      PieChartSectionData(
        value: math.max(widget.totalTax * animValue, 0.001),
        color: AppColors.error,
        radius: isTaxTouched ? 38 : 32,
        title: isTaxTouched
            ? '${(widget.totalTax / total * 100).toStringAsFixed(1)}%'
            : '',
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        titlePositionPercentageOffset: 0.55,
        badgePositionPercentageOffset: 1.0,
      ),
    ];
  }
}

/// Legend row widget for the pie chart — shows color dot + label + amount.
class ChartLegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final String amount;

  const ChartLegendItem({
    super.key,
    required this.color,
    required this.label,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          Text(
            amount,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
