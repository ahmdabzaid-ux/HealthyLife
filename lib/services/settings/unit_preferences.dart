import 'package:shared_preferences/shared_preferences.dart';

import '../account_scope.dart';

/// Height and weight units, stored per account.
///
/// The prototype has no profile API yet, so these values only drive what the
/// profile forms ask for. When height and weight are actually stored, keep
/// them in metric and convert for display using these units.
class UnitPreferences {
  const UnitPreferences({required this.metric});

  final bool metric;

  static const UnitPreferences defaults = UnitPreferences(metric: true);

  static String get _key =>
      AccountScope.key('healthylife_settings_metric_units');

  static Future<UnitPreferences> load() async {
    final prefs = await SharedPreferences.getInstance();
    return UnitPreferences(metric: prefs.getBool(_key) ?? true);
  }

  static Future<void> setMetric(bool metric) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, metric);
  }

  String get heightUnit => metric ? 'cm' : 'in';
  String get weightUnit => metric ? 'kg' : 'lb';
}
