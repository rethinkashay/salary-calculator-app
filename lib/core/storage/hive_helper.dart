// ============================================================================
// hive_helper.dart — Hive Initialization & Adapter Registration
// ============================================================================
// Single entry point for all Hive setup. Called once from main.dart before
// runApp(). Responsibilities:
//   1. Initialize Hive with Flutter's app directory.
//   2. Register all TypeAdapters (one place, no duplicates).
//   3. Open required boxes and return them for dependency injection.
//
// Adding a new Hive model:
//   1. Create the model + adapter (or generate with build_runner).
//   2. Register the adapter in [_registerAdapters()].
//   3. Add a box name constant + open it in [init()].
// ============================================================================

import 'package:hive_flutter/hive_flutter.dart';

import '../../features/tax_calculator/data/saved_calculation.dart';
import '../util/review_helper.dart';

/// Box name constants — use these everywhere instead of raw strings.
abstract final class HiveBoxes {
  /// Stores [SavedCalculation] entries (the user's calculation history).
  static const String calculationHistory = 'calculation_history';

  /// Stores lightweight app-level settings (onboarding flag, etc.).
  static const String appSettings = 'app_settings';
}

/// Centralized Hive initialization helper.
///
/// Usage in main.dart:
/// ```dart
/// void main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await HiveHelper.init();
///   runApp(const ProviderScope(child: SalaryCalculatorApp()));
/// }
/// ```
abstract final class HiveHelper {
  /// Whether Hive has already been initialized this session.
  ///
  /// Prevents double-initialization which would throw a Hive error.
  static bool _initialized = false;

  /// Initializes Hive, registers all adapters, and opens required boxes.
  ///
  /// Safe to call multiple times — subsequent calls are no-ops.
  static Future<void> init() async {
    if (_initialized) return;

    // Initialize Hive with the default Flutter app documents directory.
    await Hive.initFlutter();

    // Register all TypeAdapters before opening any typed boxes.
    _registerAdapters();

    // Open all boxes the app needs at startup.
    await _openBoxes();

    _initialized = true;
  }

  /// Returns the already-opened calculation history box.
  ///
  /// Throws a [HiveError] if called before [init()].
  static Box<SavedCalculation> get calculationHistoryBox =>
      Hive.box<SavedCalculation>(HiveBoxes.calculationHistory);

  // ── Onboarding Flag ──────────────────────────────────────────────────

  static const String _hasSeenOnboardingKey = 'has_seen_onboarding';

  /// Whether the user has already seen the onboarding/welcome screen.
  ///
  /// Returns `false` on the very first launch (key doesn't exist yet).
  static bool get hasSeenOnboarding =>
      Hive.box(HiveBoxes.appSettings).get(_hasSeenOnboardingKey, defaultValue: false) as bool;

  /// Marks the onboarding as completed so the welcome screen is skipped
  /// on subsequent launches.
  static Future<void> setHasSeenOnboarding(bool value) =>
      Hive.box(HiveBoxes.appSettings).put(_hasSeenOnboardingKey, value);

  /// Registers all Hive TypeAdapters.
  ///
  /// Each adapter is registered only if its typeId isn't already taken,
  /// making this safe for hot-restart during development.
  static void _registerAdapters() {
    if (!Hive.isAdapterRegistered(SavedCalculationAdapter().typeId)) {
      Hive.registerAdapter(SavedCalculationAdapter());
    }
    // ── Register future adapters here ──────────────────────────────────
    // if (!Hive.isAdapterRegistered(UserPreferencesAdapter().typeId)) {
    //   Hive.registerAdapter(UserPreferencesAdapter());
    // }
  }

  /// Opens all Hive boxes required at app startup.
  static Future<void> _openBoxes() async {
    await Hive.openBox<SavedCalculation>(HiveBoxes.calculationHistory);
    await Hive.openBox(HiveBoxes.appSettings);

    // Open the review tracking box (lightweight, stores 2 keys).
    await ReviewHelper.init();
  }

  /// Closes all open boxes. Call during app disposal or testing teardown.
  static Future<void> dispose() async {
    await Hive.close();
    _initialized = false;
  }
}
