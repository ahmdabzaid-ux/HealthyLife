import '../models/weight_entry.dart';

/// Data boundary for body-weight tracking.
///
/// The Progress screens depend on this interface, so a backend implementation
/// can replace the local one without touching the UI.
abstract class WeightRepository {
  /// Newest measurement first.
  Future<List<WeightEntry>> getEntries();

  Future<WeightEntry> addEntry({
    required double weightKg,
    required DateTime recordedAt,
  });

  Future<void> updateEntry(WeightEntry entry);

  Future<void> deleteEntry(String id);

  /// The weight the user wants to reach, in kilograms. Null until they set one.
  Future<double?> getTargetWeightKg();

  Future<void> setTargetWeightKg(double? targetKg);
}
