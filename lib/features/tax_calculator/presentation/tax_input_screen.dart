// ============================================================================
// tax_input_screen.dart — CTC Input Form
// ============================================================================
// A clean, focused single-field form. The user enters their annual CTC,
// taps "Calculate", and is navigated to the result screen.
//
// All state is managed via taxControllerProvider — this widget contains
// zero business logic.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/ads/interstitial_ad_service.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/util/review_helper.dart';
import 'tax_controller.dart';

class TaxInputScreen extends ConsumerStatefulWidget {
  const TaxInputScreen({super.key});

  @override
  ConsumerState<TaxInputScreen> createState() => _TaxInputScreenState();
}

class _TaxInputScreenState extends ConsumerState<TaxInputScreen> {
  final _ctcController = TextEditingController();
  final _focusNode = FocusNode();
  bool _isCalculating = false;

  @override
  void initState() {
    super.initState();
    // Sync text field with any existing state (e.g., back-navigation).
    final currentText = ref.read(taxControllerProvider).ctcText;
    if (currentText.isNotEmpty) {
      _ctcController.text = currentText;
    }
  }

  @override
  void dispose() {
    _ctcController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _onCalculate() async {
    if (_isCalculating) return;

    setState(() => _isCalculating = true);

    final success =
        await ref.read(taxControllerProvider.notifier).calculate();

    if (mounted) {
      setState(() => _isCalculating = false);
      if (success) {
        _focusNode.unfocus();

        // Track this successful calculation for the review prompt.
        ReviewHelper.recordCalculation();

        // Show an interstitial ad on every 3rd calculation.
        ref.read(interstitialAdServiceProvider).maybeShowAd();

        context.push(RoutePaths.taxResult);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(taxControllerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = screenWidth > 600 ? screenWidth * 0.15 : 24.0;

    return Scaffold(
      // ── App Bar ──────────────────────────────────────────────────────────
      appBar: AppBar(
        title: const Text('Tax Calculator'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),

      // ── Body ─────────────────────────────────────────────────────────────
      body: SafeArea(
        child: GestureDetector(
          onTap: () => _focusNode.unfocus(),
          behavior: HitTestBehavior.opaque,
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPad,
              vertical: 32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 24),

                // ── Hero Icon ──────────────────────────────────────────────
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreenTint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    size: 36,
                    color: AppColors.primaryGreen,
                  ),
                ),
                const SizedBox(height: 28),

                // ── Title ──────────────────────────────────────────────────
                Text(
                  'Calculate Your\nIncome Tax',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'New Tax Regime FY 2025-26',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? AppColors.dark.textSecondary
                            : AppColors.light.textSecondary,
                      ),
                ),
                const SizedBox(height: 36),

                // ── CTC Input Card ─────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.dark.surface
                        : AppColors.light.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? AppColors.dark.border
                          : AppColors.light.border,
                    ),
                    boxShadow: isDark
                        ? null
                        : [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Label
                      Text(
                        'Annual CTC',
                        style:
                            Theme.of(context).textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppColors.dark.textSecondary
                                      : AppColors.light.textSecondary,
                                ),
                      ),
                      const SizedBox(height: 10),

                      // Input field
                      TextField(
                        controller: _ctcController,
                        focusNode: _focusNode,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[\d,]'),
                          ),
                        ],
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                        decoration: InputDecoration(
                          prefixIcon: Padding(
                            padding: const EdgeInsets.only(left: 16, right: 8),
                            child: Text(
                              '\u20B9',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          ),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 0,
                            minHeight: 0,
                          ),
                          hintText: 'e.g. 12,00,000',
                          hintStyle: TextStyle(
                            color: isDark
                                ? AppColors.dark.textMuted
                                : AppColors.light.textMuted,
                            fontWeight: FontWeight.w400,
                          ),
                          errorText: state.inputError,
                          errorMaxLines: 2,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 18,
                          ),
                        ),
                        onChanged: (value) {
                          ref
                              .read(taxControllerProvider.notifier)
                              .updateCtc(value);
                        },
                        onSubmitted: (_) => _onCalculate(),
                        textInputAction: TextInputAction.done,
                      ),
                      const SizedBox(height: 14),

                      // Regime badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreenTint,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_rounded,
                              size: 16,
                              color: AppColors.primaryGreen,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'New Regime 2025 (Default)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── Info Chips ──────────────────────────────────────────────
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoChip(
                      icon: Icons.shield_outlined,
                      label: '100% Offline',
                      isDark: isDark,
                    ),
                    _InfoChip(
                      icon: Icons.bolt_rounded,
                      label: 'Instant Results',
                      isDark: isDark,
                    ),
                    _InfoChip(
                      icon: Icons.history_rounded,
                      label: 'Auto-Saved',
                      isDark: isDark,
                    ),
                  ],
                ),

                const SizedBox(height: 100), // space for FAB
              ],
            ),
          ),
        ),
      ),

      // ── Floating Action Button ───────────────────────────────────────────
      floatingActionButton: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPad - 8),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: FloatingActionButton.extended(
            onPressed: _isCalculating ? null : _onCalculate,
            elevation: 3,
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            icon: _isCalculating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.calculate_rounded, size: 24),
            label: Text(
              _isCalculating ? 'Calculating...' : 'Calculate Tax',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

/// Small informational chip displayed below the input card.
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.dark.surface : AppColors.light.inputFill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? AppColors.dark.border : AppColors.light.border,
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: isDark
                ? AppColors.dark.textSecondary
                : AppColors.light.textSecondary,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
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
