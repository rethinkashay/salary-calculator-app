// ============================================================================
// calculation_history_repo.dart — Offline Calculation History Repository
// ============================================================================
// Provides CRUD operations on the user's saved tax calculations, backed
// entirely by Hive (local, offline, sub-millisecond reads).
//
// Exposed to the widget tree via [historyRepositoryProvider] (Riverpod).
//
// Data flow:
//   UI → Provider → CalculationHistoryRepo → Hive Box<SavedCalculation>
//
// All public methods are synchronous or return fast Futures (Hive writes
// are async but complete in <1ms for small objects on any modern device).
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/storage/hive_helper.dart';
import '../../../domain/entities/salary_breakdown.dart';
import 'saved_calculation.dart';

// ────────────────────────────────────────────────────────────────────────────
// Riverpod Provider
// ────────────────────────────────────────────────────────────────────────────

/// Exposes a singleton [CalculationHistoryRepo] to the entire app.
///
/// Usage in a widget or another provider:
/// ```dart
/// final repo = ref.read(historyRepositoryProvider);
/// await repo.saveCalculation(breakdown);
/// final history = repo.getHistory();
/// ```
final historyRepositoryProvider = Provider<CalculationHistoryRepo>((ref) {
  return CalculationHistoryRepo(HiveHelper.calculationHistoryBox);
});

// ────────────────────────────────────────────────────────────────────────────
// Repository
// ────────────────────────────────────────────────────────────────────────────

/// Repository for persisting and retrieving tax calculation history.
///
/// Wraps a `Box<SavedCalculation>` and provides a clean API so the rest
/// of the app never touches Hive directly.
class CalculationHistoryRepo {
  final Box<SavedCalculation> _box;

  /// Creates a repository backed by the given Hive [box].
  ///
  /// In production, pass [HiveHelper.calculationHistoryBox].
  /// In tests, pass a mock or in-memory box.
  CalculationHistoryRepo(this._box);

  // ── CREATE ────────────────────────────────────────────────────────────

  /// Persists a [SalaryBreakdown] as a [SavedCalculation] entry.
  ///
  /// Extracts the key display fields from the full breakdown and stores
  /// them as primitives for fast Hive serialization.
  ///
  /// Returns the generated ID of the saved entry.
  Future<String> saveCalculation(SalaryBreakdown breakdown) async {
    final id = _generateId();
    final entry = SavedCalculation(
      id: id,
      annualCtc: breakdown.annualCtc,
      totalTax: breakdown.totalTax,
      monthlyTakeHome: breakdown.monthlyTakeHome,
      netAnnualIncome: breakdown.netAnnualIncome,
      effectiveTaxRate: breakdown.effectiveTaxRate,
      regime: breakdown.regime.name,
      savedAtMs: DateTime.now().millisecondsSinceEpoch,
    );

    // Hive put() is async but blazing fast for small objects.
    // Using the ID as the key allows O(1) lookups and deletes.
    await _box.put(id, entry);
    return id;
  }

  // ── READ ──────────────────────────────────────────────────────────────

  /// Returns all saved calculations, sorted by most recent first.
  ///
  /// This is a synchronous read — Hive boxes are memory-mapped after
  /// being opened, so values are available instantly.
  List<SavedCalculation> getHistory() {
    final entries = _box.values.toList();
    // Sort descending by timestamp (newest first).
    entries.sort((a, b) => b.savedAtMs.compareTo(a.savedAtMs));
    return entries;
  }

  /// Returns a single saved calculation by its [id], or null if not found.
  SavedCalculation? getById(String id) => _box.get(id);

  /// Returns the total number of saved calculations.
  int get count => _box.length;

  /// Whether the history is empty.
  bool get isEmpty => _box.isEmpty;

  // ── DELETE ────────────────────────────────────────────────────────────

  /// Deletes a single calculation by its [id].
  ///
  /// No-op if the ID doesn't exist (safe to call with stale references).
  Future<void> deleteCalculation(String id) async {
    await _box.delete(id);
  }

  /// Deletes all saved calculations. Use with caution.
  Future<void> clearHistory() async {
    await _box.clear();
  }

  // ── PRIVATE HELPERS ───────────────────────────────────────────────────

  /// Generates a simple unique ID from the current timestamp + a hash.
  ///
  /// Format: "calc_<epoch_ms>_<hash>" — guaranteed unique for
  /// single-user local storage (no UUID dependency needed).
  static String _generateId() {
    final now = DateTime.now();
    final ms = now.millisecondsSinceEpoch;
    // Mix in microseconds for sub-millisecond uniqueness.
    final hash = (now.microsecond * 31 + ms).toRadixString(36);
    return 'calc_${ms}_$hash';
  }
}
