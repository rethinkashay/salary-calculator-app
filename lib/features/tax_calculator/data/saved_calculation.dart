// ============================================================================
// saved_calculation.dart — Hive Data Model
// ============================================================================
// Lightweight model optimized for Hive's binary storage engine.
//
// Design decisions:
//   • ONLY primitive types (double, int, String, bool) — Hive serializes
//     these natively with zero overhead. No custom adapters needed at the
//     storage level.
//   • Stores the KEY computed outputs, not the full SalaryBreakdown. The
//     full breakdown can always be re-derived from CTC via CalculateTaxUseCase.
//   • Timestamp stored as millisecondsSinceEpoch (int) instead of DateTime
//     for Hive compatibility and sort performance.
//   • A hand-written TypeAdapter is provided so the app works immediately
//     without running build_runner. The @HiveType/@HiveField annotations
//     are also present for future code generation if preferred.
//
// Hive TypeId: 0  (register this ONCE in HiveHelper)
// ============================================================================

import 'package:hive/hive.dart';

part 'saved_calculation.g.dart';

/// A single saved tax calculation entry, stored offline in Hive.
///
/// This is the persistence-layer representation. It intentionally holds
/// only the fields a user needs to see in their history list, plus enough
/// data to re-open or re-compute the full breakdown.
@HiveType(typeId: 0)
class SavedCalculation extends HiveObject {
  /// Unique identifier for this entry (UUID v4 string).
  @HiveField(0)
  final String id;

  /// Annual CTC that was entered by the user (in ₹).
  @HiveField(1)
  final double annualCtc;

  /// Total tax liability computed for this CTC (in ₹).
  @HiveField(2)
  final double totalTax;

  /// Monthly take-home pay after tax (in ₹).
  @HiveField(3)
  final double monthlyTakeHome;

  /// Net annual income after tax deduction (in ₹).
  @HiveField(4)
  final double netAnnualIncome;

  /// Effective tax rate as a percentage (e.g., 13.91).
  @HiveField(5)
  final double effectiveTaxRate;

  /// Tax regime used: "newRegime2025" or "oldRegime".
  @HiveField(6)
  final String regime;

  /// When this calculation was saved (milliseconds since epoch, UTC).
  @HiveField(7)
  final int savedAtMs;

  SavedCalculation({
    required this.id,
    required this.annualCtc,
    required this.totalTax,
    required this.monthlyTakeHome,
    required this.netAnnualIncome,
    required this.effectiveTaxRate,
    required this.regime,
    required this.savedAtMs,
  });

  /// Convenience getter — reconstructs [DateTime] from the stored timestamp.
  DateTime get savedAt => DateTime.fromMillisecondsSinceEpoch(savedAtMs);

  /// Formatted CTC string for display (e.g., "₹12,00,000").
  String get ctcFormatted => '₹${_formatIndian(annualCtc)}';

  /// Formatted monthly take-home for display (e.g., "₹94,042").
  String get takeHomeFormatted => '₹${_formatIndian(monthlyTakeHome)}';

  /// Indian number formatting (lakhs/crores grouping).
  static String _formatIndian(double value) {
    final rounded = value.round();
    final str = rounded.toString();
    if (str.length <= 3) return str;

    // Last 3 digits
    final last3 = str.substring(str.length - 3);
    // Remaining digits, grouped in pairs from right
    final remaining = str.substring(0, str.length - 3);
    final buffer = StringBuffer();
    for (var i = remaining.length - 1; i >= 0; i--) {
      buffer.write(remaining[remaining.length - 1 - i]);
      // Insert comma after every 2 digits from the right, except at the end
      final posFromRight = remaining.length - 1 - i;
      if (posFromRight > 0 && posFromRight % 2 == 0 && i > 0) {
        buffer.write(',');
      }
    }
    // Rebuild: the buffer was built left-to-right so it's already correct
    // Actually let me redo this more clearly
    return _formatIndianInt(rounded);
  }

  static String _formatIndianInt(int value) {
    if (value < 0) return '-${_formatIndianInt(-value)}';
    final str = value.toString();
    if (str.length <= 3) return str;

    final last3 = str.substring(str.length - 3);
    var rest = str.substring(0, str.length - 3);

    // Group remaining digits in pairs from the right.
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);

    return '${groups.join(',')},${last3}';
  }

  @override
  String toString() =>
      'SavedCalculation(id: $id, ctc: $ctcFormatted, tax: ₹${totalTax.round()})';
}
