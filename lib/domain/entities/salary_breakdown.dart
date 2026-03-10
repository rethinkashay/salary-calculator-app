// ============================================================================
// salary_breakdown.dart — Domain Entity (Pure Dart)
// ============================================================================
// Immutable value object that holds every computed component of a salary
// after tax calculation. This is the OUTPUT of [CalculateTaxUseCase].
//
// Design notes:
//   • No Flutter imports — this is a pure domain entity.
//   • All monetary values are in INR (₹), stored as [double] for precision
//     with fractional paisa during intermediate math. Final display should
//     round to the nearest rupee.
//   • The class is immutable (all fields final) to prevent accidental mutation
//     when passed across providers or cached in Hive.
// ============================================================================

/// Complete salary and tax breakdown for a given annual CTC.
///
/// Every field represents an **annual** amount unless explicitly noted.
///
/// ```text
///  CTC (Annual)
///    └─ Gross Salary (= CTC for this phase; employer PF etc. in future)
///        ├─ Standard Deduction (₹75,000 for New Regime 2025)
///        └─ Taxable Income (= Gross − Std Deduction, floored at 0)
///            ├─ Tax Before Cess (slab-wise computation)
///            │   └─ Section 87A Rebate applied if eligible
///            ├─ Health & Education Cess (4% of tax)
///            └─ Total Tax (tax + cess)
///                └─ Net Annual Income (= Gross − Total Tax)
///                    └─ Monthly Take-Home (= Net / 12)
/// ```
class SalaryBreakdown {
  /// The original annual Cost to Company entered by the user.
  final double annualCtc;

  /// Gross salary derived from CTC.
  ///
  /// In this phase, gross = CTC. Future phases may subtract employer
  /// contributions (EPF, gratuity) from CTC to arrive at gross.
  final double grossSalary;

  /// Standard deduction allowed under the chosen tax regime.
  final double standardDeduction;

  /// Income on which tax slabs are applied.
  ///
  /// `taxableIncome = max(0, grossSalary - standardDeduction)`
  final double taxableIncome;

  /// Raw tax computed by applying slab rates, **before** rebate & cess.
  final double taxBeforeRebate;

  /// Whether Section 87A rebate was applied (taxable income ≤ ₹7,00,000).
  final bool rebateApplied;

  /// Tax amount after applying Section 87A rebate (may be zero).
  final double taxAfterRebate;

  /// 4% Health & Education Cess on [taxAfterRebate].
  final double healthAndEducationCess;

  /// Final tax liability: `taxAfterRebate + healthAndEducationCess`.
  final double totalTax;

  /// Annual take-home: `grossSalary - totalTax`.
  final double netAnnualIncome;

  /// Monthly take-home: `netAnnualIncome / 12`.
  final double monthlyTakeHome;

  /// The tax regime used for this calculation.
  final TaxRegime regime;

  const SalaryBreakdown({
    required this.annualCtc,
    required this.grossSalary,
    required this.standardDeduction,
    required this.taxableIncome,
    required this.taxBeforeRebate,
    required this.rebateApplied,
    required this.taxAfterRebate,
    required this.healthAndEducationCess,
    required this.totalTax,
    required this.netAnnualIncome,
    required this.monthlyTakeHome,
    required this.regime,
  });

  /// Effective tax rate as a percentage of gross salary.
  ///
  /// Returns 0.0 if gross salary is zero (avoids division by zero).
  double get effectiveTaxRate =>
      grossSalary > 0 ? (totalTax / grossSalary) * 100 : 0.0;

  /// Marginal tax slab that the top rupee of taxable income falls into.
  ///
  /// Useful for displaying "You are in the X% bracket" in the UI.
  double get marginalRate {
    if (taxableIncome <= 300000) return 0;
    if (taxableIncome <= 700000) return 5;
    if (taxableIncome <= 1000000) return 10;
    if (taxableIncome <= 1200000) return 15;
    if (taxableIncome <= 1500000) return 20;
    return 30;
  }

  @override
  String toString() {
    return 'SalaryBreakdown('
        'ctc: ₹${annualCtc.toStringAsFixed(0)}, '
        'taxable: ₹${taxableIncome.toStringAsFixed(0)}, '
        'totalTax: ₹${totalTax.toStringAsFixed(0)}, '
        'takeHome: ₹${monthlyTakeHome.toStringAsFixed(0)}/mo, '
        'effectiveRate: ${effectiveTaxRate.toStringAsFixed(2)}%, '
        'regime: ${regime.name})';
  }
}

/// Supported Indian income tax regimes.
///
/// The Old Regime allows granular deductions (80C, 80D, HRA, etc.).
/// The New Regime (2025) offers lower slab rates but fewer deductions.
enum TaxRegime {
  /// New Tax Regime introduced in Budget 2025.
  /// Lower rates, limited deductions (only standard deduction ₹75,000).
  newRegime2025,

  /// Old / Legacy Tax Regime.
  /// Higher rates but supports 80C, 80D, HRA, LTA, and other deductions.
  /// (Implementation deferred to a future phase.)
  oldRegime,
}
