// ============================================================================
// calculate_tax_usecase.dart — Core Tax Calculation Engine (Pure Dart)
// ============================================================================
// This is the financial heart of the application. It takes an annual CTC and
// returns a fully computed [SalaryBreakdown] with zero Flutter dependencies.
//
// Architecture:
//   • [TaxConstants]   — All configurable financial parameters in one place.
//   • [TaxSlab]        — A single slab definition (floor, ceiling, rate).
//   • [CalculateTaxUseCase] — The orchestrator: CTC in → SalaryBreakdown out.
//
// Correctness notes:
//   • Slab computation is cumulative (each slab taxes only its own band).
//   • Section 87A rebate zeroes out tax when taxable income ≤ ₹7,00,000.
//   • Cess is applied AFTER rebate, on the final tax amount.
//   • All edge cases (zero CTC, CTC < std deduction, negative) are handled.
//
// NO async. NO I/O. NO Flutter. Pure, testable, deterministic math.
// ============================================================================

import '../entities/salary_breakdown.dart';

// ────────────────────────────────────────────────────────────────────────────
// Tax Constants — New Regime 2025
// ────────────────────────────────────────────────────────────────────────────

/// Centralised, configurable financial constants for the New Tax Regime 2025.
///
/// When the government announces budget changes, update ONLY this class.
/// Every other piece of code reads from here — single source of truth.
abstract final class TaxConstants {
  /// Standard deduction available under the New Regime (Budget 2025).
  ///
  /// This is the only deduction allowed; 80C/80D/HRA do NOT apply here.
  static const double standardDeduction = 75000;

  /// Health & Education Cess rate applied on the computed tax amount.
  ///
  /// Cess = 4% of (tax after rebate).
  static const double cessRate = 0.04;

  /// Section 87A rebate threshold.
  ///
  /// If taxable income (after standard deduction) is at or below this limit,
  /// the entire tax liability is waived via rebate.
  static const double rebateThreshold = 700000;

  /// Income tax slabs for the New Regime (FY 2025-26 / AY 2026-27).
  ///
  /// Each slab taxes ONLY the income within its band (cumulative method).
  ///
  /// ```
  /// ₹0        – ₹3,00,000  →  0%    (Nil)
  /// ₹3,00,001 – ₹7,00,000  →  5%
  /// ₹7,00,001 – ₹10,00,000 →  10%
  /// ₹10,00,001– ₹12,00,000 →  15%
  /// ₹12,00,001– ₹15,00,000 →  20%
  /// Above ₹15,00,000        →  30%
  /// ```
  static const List<TaxSlab> slabs = [
    TaxSlab(lowerLimit: 0, upperLimit: 300000, rate: 0.00),
    TaxSlab(lowerLimit: 300000, upperLimit: 700000, rate: 0.05),
    TaxSlab(lowerLimit: 700000, upperLimit: 1000000, rate: 0.10),
    TaxSlab(lowerLimit: 1000000, upperLimit: 1200000, rate: 0.15),
    TaxSlab(lowerLimit: 1200000, upperLimit: 1500000, rate: 0.20),
    TaxSlab(lowerLimit: 1500000, upperLimit: double.infinity, rate: 0.30),
  ];
}

// ────────────────────────────────────────────────────────────────────────────
// TaxSlab — Value Object
// ────────────────────────────────────────────────────────────────────────────

/// Represents a single income tax slab with a rate applied to income
/// falling between [lowerLimit] (exclusive) and [upperLimit] (inclusive).
///
/// Example: `TaxSlab(300000, 700000, 0.05)` means 5% tax on income
/// between ₹3L and ₹7L.
class TaxSlab {
  /// Income floor for this slab (exclusive — income up to this is taxed
  /// by the previous slab).
  final double lowerLimit;

  /// Income ceiling for this slab (inclusive).
  /// Use [double.infinity] for the highest (uncapped) slab.
  final double upperLimit;

  /// Tax rate for this slab, expressed as a decimal (e.g., 0.05 = 5%).
  final double rate;

  const TaxSlab({
    required this.lowerLimit,
    required this.upperLimit,
    required this.rate,
  });

  /// The width of this slab in rupees.
  ///
  /// Returns [double.infinity] for the uncapped top slab.
  double get bandwidth => upperLimit - lowerLimit;

  /// Human-readable rate as a percentage string (e.g., "5%").
  String get rateLabel => '${(rate * 100).toStringAsFixed(0)}%';
}

// ────────────────────────────────────────────────────────────────────────────
// CalculateTaxUseCase — The Engine
// ────────────────────────────────────────────────────────────────────────────

/// Pure, synchronous tax calculation engine.
///
/// Usage:
/// ```dart
/// final useCase = CalculateTaxUseCase();
/// final result  = useCase.execute(annualCtc: 1200000);
/// print(result.monthlyTakeHome); // ₹ per month after tax
/// ```
///
/// This class is intentionally stateless. It can be instantiated once and
/// reused across the app (or called as a static method via [calculate]).
class CalculateTaxUseCase {
  const CalculateTaxUseCase();

  // ── Public API ──────────────────────────────────────────────────────────

  /// Computes the full salary & tax breakdown for the given [annualCtc].
  ///
  /// Parameters:
  ///   • [annualCtc] — Annual Cost to Company in INR.
  ///   • [regime] — Tax regime to apply (defaults to New Regime 2025).
  ///
  /// Edge cases handled:
  ///   • **CTC ≤ 0**: Returns a zeroed-out breakdown (no negative tax).
  ///   • **CTC < Standard Deduction**: Taxable income floors at ₹0.
  ///   • **CTC producing taxable ≤ ₹7L**: Section 87A rebate wipes tax to 0.
  ///
  /// Throws:
  ///   • Nothing. This method is safe for all double inputs including 0.
  SalaryBreakdown execute({
    required double annualCtc,
    TaxRegime regime = TaxRegime.newRegime2025,
  }) {
    // ── Step 0: Guard against non-positive CTC ──────────────────────────
    if (annualCtc <= 0) {
      return _zeroBreakdown(annualCtc, regime);
    }

    // ── Step 1: Derive Gross Salary ─────────────────────────────────────
    // In this phase, Gross = CTC. Future phases will subtract employer
    // contributions (EPF employer share, gratuity) from CTC.
    final double grossSalary = annualCtc;

    // ── Step 2: Apply Standard Deduction ────────────────────────────────
    // New Regime 2025 allows a flat ₹75,000 standard deduction.
    // No other deductions (80C, 80D, HRA) are permitted.
    final double standardDeduction = TaxConstants.standardDeduction;

    // ── Step 3: Compute Taxable Income ──────────────────────────────────
    // Floor at zero — if CTC is below the standard deduction, taxable = 0.
    final double taxableIncome = _max0(grossSalary - standardDeduction);

    // ── Step 4: Slab-wise Tax Computation ───────────────────────────────
    // Walk through each slab and tax only the portion of income that
    // falls within that slab's band.
    //
    //   Example for taxable = ₹12,00,000:
    //     Slab 0–3L  @ 0%  → ₹0
    //     Slab 3–7L  @ 5%  → ₹20,000
    //     Slab 7–10L @ 10% → ₹30,000
    //     Slab 10–12L@ 15% → ₹30,000
    //     Total before rebate = ₹80,000
    final double taxBeforeRebate = _computeSlabTax(taxableIncome);

    // ── Step 5: Section 87A Rebate ──────────────────────────────────────
    // If total taxable income ≤ ₹7,00,000, the ENTIRE tax is rebated to ₹0.
    // This effectively makes income up to ~₹7.75L (7L + 75K std deduction)
    // completely tax-free under the New Regime.
    final bool rebateApplied =
        taxableIncome <= TaxConstants.rebateThreshold && taxBeforeRebate > 0;
    final double taxAfterRebate = rebateApplied ? 0.0 : taxBeforeRebate;

    // ── Step 6: Health & Education Cess ─────────────────────────────────
    // 4% cess is levied on the tax amount AFTER rebate.
    // If rebate brought tax to 0, cess is also 0.
    final double cess = taxAfterRebate * TaxConstants.cessRate;

    // ── Step 7: Total Tax Liability ─────────────────────────────────────
    final double totalTax = taxAfterRebate + cess;

    // ── Step 8: Take-Home Computation ───────────────────────────────────
    // Net = Gross − Total Tax. Monthly = Net / 12.
    final double netAnnualIncome = grossSalary - totalTax;
    final double monthlyTakeHome = netAnnualIncome / 12;

    return SalaryBreakdown(
      annualCtc: annualCtc,
      grossSalary: grossSalary,
      standardDeduction: standardDeduction,
      taxableIncome: taxableIncome,
      taxBeforeRebate: taxBeforeRebate,
      rebateApplied: rebateApplied,
      taxAfterRebate: taxAfterRebate,
      healthAndEducationCess: cess,
      totalTax: totalTax,
      netAnnualIncome: netAnnualIncome,
      monthlyTakeHome: monthlyTakeHome,
      regime: regime,
    );
  }

  /// Convenience static method — same as [execute] but callable without
  /// instantiating the class.
  ///
  /// ```dart
  /// final result = CalculateTaxUseCase.calculate(annualCtc: 1500000);
  /// ```
  static SalaryBreakdown calculate({
    required double annualCtc,
    TaxRegime regime = TaxRegime.newRegime2025,
  }) {
    return const CalculateTaxUseCase().execute(
      annualCtc: annualCtc,
      regime: regime,
    );
  }

  // ── Private Helpers ─────────────────────────────────────────────────────

  /// Walks through [TaxConstants.slabs] and computes cumulative tax.
  ///
  /// For each slab, only the income that falls WITHIN that slab's band
  /// is taxed at that slab's rate. Income below the slab is ignored
  /// (already taxed by a lower slab), and income above the slab is
  /// deferred to the next one.
  ///
  /// ```
  /// taxable = ₹8,50,000
  ///
  /// Slab [0, 3L]   → taxed amount = 3,00,000 × 0%  = ₹0
  /// Slab [3L, 7L]  → taxed amount = 4,00,000 × 5%  = ₹20,000
  /// Slab [7L, 10L] → taxed amount = 1,50,000 × 10% = ₹15,000
  ///                                                   ────────
  ///                                          Total  = ₹35,000
  /// ```
  static double _computeSlabTax(double taxableIncome) {
    double tax = 0;

    for (final slab in TaxConstants.slabs) {
      if (taxableIncome <= slab.lowerLimit) {
        // Income doesn't reach this slab — stop early.
        break;
      }

      // The portion of income falling inside this slab's band.
      //   • If income exceeds the slab ceiling → full bandwidth is taxed.
      //   • If income is within the slab      → only the overflow above
      //     the lower limit is taxed.
      final double taxableInSlab =
          _min(taxableIncome, slab.upperLimit) - slab.lowerLimit;

      tax += taxableInSlab * slab.rate;
    }

    return tax;
  }

  /// Returns a [SalaryBreakdown] with all values set to zero.
  ///
  /// Used when CTC ≤ 0 to avoid nonsensical negative tax computations.
  static SalaryBreakdown _zeroBreakdown(double ctc, TaxRegime regime) {
    return SalaryBreakdown(
      annualCtc: ctc,
      grossSalary: 0,
      standardDeduction: 0,
      taxableIncome: 0,
      taxBeforeRebate: 0,
      rebateApplied: false,
      taxAfterRebate: 0,
      healthAndEducationCess: 0,
      totalTax: 0,
      netAnnualIncome: 0,
      monthlyTakeHome: 0,
      regime: regime,
    );
  }

  /// Clamps a value to a minimum of zero.
  static double _max0(double value) => value < 0 ? 0 : value;

  /// Returns the smaller of two doubles (avoids importing dart:math).
  static double _min(double a, double b) => a < b ? a : b;
}
