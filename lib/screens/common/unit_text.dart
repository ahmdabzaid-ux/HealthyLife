import '../../app/app_strings.dart';
import 'app_format.dart';
import '../../models/weight_entry.dart';
import '../../services/settings/unit_preferences.dart';

/// A weight in the unit the user picked, one decimal: "70.5" in metric and
/// "155.4" in imperial. Weights are stored in kilograms everywhere, so every
/// screen that prints one goes through here.
String appWeightValue(double kilograms) =>
    weightFormatKg(UnitPreferences.current.fromKilograms(kilograms));

/// A weight change in the unit the user picked, with its sign: "+0.8" or
/// "−1.8". [deltaKilograms] may be negative.
String appWeightSignedValue(double deltaKilograms) =>
    weightFormatSignedKg(UnitPreferences.current.fromKilograms(deltaKilograms));

/// The unit label for a weight: 'kg' or 'lb'.
String get appWeightUnitKey => UnitPreferences.current.metric ? 'kg' : 'lb';

/// The unit label for a height: 'cm' or 'in'.
String get appHeightUnitKey => UnitPreferences.current.metric ? 'cm' : 'in';

/// The same label for code that paints without a [BuildContext].
String appWeightUnitLabel({required bool isArabic}) =>
    trPlain(appWeightUnitKey, isArabic: isArabic);

/// The sentence key that names the unit, for text with the unit built in:
/// the metric sentence is the one the app shipped with, so it stays as it is.
String appWeightSentenceKey(String metricKey, String imperialKey) =>
    UnitPreferences.current.metric ? metricKey : imperialKey;

/// A weight the user typed in the picked unit, as kilograms.
double? appWeightFromInput(String? input) {
  final double? typed = appParseNumber(input);
  return typed == null ? null : UnitPreferences.current.toKilograms(typed);
}
