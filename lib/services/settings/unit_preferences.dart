import 'package:shared_preferences/shared_preferences.dart';

import '../account_scope.dart';

/// Height and weight units, stored per account.
///
/// Height and weight are stored in metric everywhere (centimetres and
/// kilograms); these units only change what the forms ask for and how the
/// values are shown. Use [toCentimeters] and [toKilograms] before saving a
/// value the user typed.
class UnitPreferences {
  const UnitPreferences({required this.metric});

  final bool metric;

  static const UnitPreferences defaults = UnitPreferences(metric: true);

  /// The settings the app last loaded or saved, so a screen that only shows a
  /// weight or a height can format it without an async read. [load] sets it at
  /// launch and [setMetric] keeps it in step with the saved choice.
  static UnitPreferences current = defaults;

  static String get _key =>
      AccountScope.key('healthylife_settings_metric_units');

  static Future<UnitPreferences> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = UnitPreferences(
      metric: prefs.getBool(_key) ?? defaults.metric,
    );
    current = saved;
    return saved;
  }

  static Future<void> setMetric(bool metric) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, metric);
    current = UnitPreferences(metric: metric);
  }

  String get heightUnit => metric ? 'cm' : 'in';
  String get weightUnit => metric ? 'kg' : 'lb';

  /// A height typed in [heightUnit] as centimetres.
  double toCentimeters(double value) => metric ? value : value * 2.54;

  /// A weight typed in [weightUnit] as kilograms.
  double toKilograms(double value) => metric ? value : value * 0.45359237;

  /// Centimetres as the unit the forms show.
  double fromCentimeters(double centimeters) =>
      metric ? centimeters : centimeters / 2.54;

  /// Kilograms as the unit the forms show.
  double fromKilograms(double kilograms) =>
      metric ? kilograms : kilograms / 0.45359237;
}
