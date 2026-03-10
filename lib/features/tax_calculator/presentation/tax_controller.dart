// ============================================================================
// tax_controller.dart — Riverpod State Management for Tax Calculation
// ============================================================================
// Bridges the UI layer to the pure-Dart CalculateTaxUseCase.
// The UI never calls the use case directly — it reads/writes through these
// providers, keeping all business logic out of widget code.
//
// Providers:
//   • taxControllerProvider  — StateNotifier managing calculation state
//   • taxResultProvider      — convenience selector for the current result
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/salary_breakdown.dart';
import '../../../domain/usecases/calculate_tax_usecase.dart';
import '../data/calculation_history_repo.dart';

// ────────────────────────────────────────────────────────────────────────────
// State
// ────────────────────────────────────────────────────────────────────────────

/// Immutable state object for the tax calculator screen.
class TaxCalculationState {
  /// The most recent salary breakdown result, or null if no calculation
  /// has been performed yet.
  final SalaryBreakdown? result;

  /// The CTC string currently in the input field (kept in sync so the
  /// controller can validate before computing).
  final String ctcText;

  /// Validation error to display beneath the input field.
  final String? inputError;

  const TaxCalculationState({
    this.result,
    this.ctcText = '',
    this.inputError,
  });

  /// Whether a valid result is available for display.
  bool get hasResult => result != null;

  TaxCalculationState copyWith({
    SalaryBreakdown? result,
    String? ctcText,
    String? inputError,
    bool clearError = false,
    bool clearResult = false,
  }) {
    return TaxCalculationState(
      result: clearResult ? null : (result ?? this.result),
      ctcText: ctcText ?? this.ctcText,
      inputError: clearError ? null : (inputError ?? this.inputError),
    );
  }
}

// ────────────────────────────────────────────────────────────────────────────
// Controller (StateNotifier)
// ────────────────────────────────────────────────────────────────────────────

/// Manages tax calculation state and coordinates between the UI,
/// the [CalculateTaxUseCase], and the [CalculationHistoryRepo].
class TaxController extends StateNotifier<TaxCalculationState> {
  final CalculationHistoryRepo _historyRepo;

  TaxController(this._historyRepo) : super(const TaxCalculationState());

  static const _useCase = CalculateTaxUseCase();

  /// Updates the stored CTC text as the user types.
  /// Clears any previous validation error on each keystroke.
  void updateCtc(String value) {
    state = state.copyWith(ctcText: value, clearError: true);
  }

  /// Validates input, runs the tax engine, and saves to history.
  ///
  /// Returns `true` if calculation succeeded (so the UI can navigate
  /// to the result screen), `false` if validation failed.
  Future<bool> calculate() async {
    // ── Validate ──────────────────────────────────────────────────────
    final trimmed = state.ctcText.trim().replaceAll(',', '');

    if (trimmed.isEmpty) {
      state = state.copyWith(inputError: 'Please enter your annual CTC');
      return false;
    }

    final ctc = double.tryParse(trimmed);
    if (ctc == null) {
      state = state.copyWith(inputError: 'Enter a valid number');
      return false;
    }

    if (ctc <= 0) {
      state = state.copyWith(inputError: 'CTC must be greater than zero');
      return false;
    }

    if (ctc > 100000000000) {
      // 1000 crore sanity cap
      state = state.copyWith(inputError: 'Please enter a realistic CTC');
      return false;
    }

    // ── Compute ───────────────────────────────────────────────────────
    final breakdown = _useCase.execute(annualCtc: ctc);

    // ── Persist ───────────────────────────────────────────────────────
    await _historyRepo.saveCalculation(breakdown);

    // ── Update state ──────────────────────────────────────────────────
    state = state.copyWith(result: breakdown, clearError: true);
    return true;
  }

  /// Resets the calculator to its initial empty state.
  void reset() {
    state = const TaxCalculationState();
  }
}

// ────────────────────────────────────────────────────────────────────────────
// Providers
// ────────────────────────────────────────────────────────────────────────────

/// The primary provider for the tax calculator feature.
///
/// Usage:
/// ```dart
/// // Read the full state:
/// final state = ref.watch(taxControllerProvider);
///
/// // Call methods:
/// ref.read(taxControllerProvider.notifier).updateCtc('1200000');
/// await ref.read(taxControllerProvider.notifier).calculate();
/// ```
final taxControllerProvider =
    StateNotifierProvider<TaxController, TaxCalculationState>((ref) {
  final historyRepo = ref.read(historyRepositoryProvider);
  return TaxController(historyRepo);
});

/// Convenience provider that exposes only the [SalaryBreakdown] result.
///
/// Returns null when no calculation has been performed.
/// Widgets that only care about the result (e.g., the chart) can watch
/// this instead of the full [TaxCalculationState].
final taxResultProvider = Provider<SalaryBreakdown?>((ref) {
  return ref.watch(taxControllerProvider).result;
});
