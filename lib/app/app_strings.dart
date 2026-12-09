import 'package:flutter/widgets.dart';

import 'app_strings_a_d.dart';
import 'app_strings_e_l.dart';
import 'app_strings_m_r.dart';
import 'app_strings_s_z.dart';

String tr(BuildContext context, String key) {
  final isArabic = Localizations.localeOf(context).languageCode == 'ar';
  final values = _strings[key];
  if (values == null) return key;
  return isArabic ? values[1] : values[0];
}

/// The same lookup as [tr] for code that paints without a [BuildContext],
/// such as a chart painter drawing an axis label.
String trPlain(String key, {required bool isArabic}) {
  final values = _strings[key];
  if (values == null) return key;
  return isArabic ? values[1] : values[0];
}

/// The same lookup as [tr], with `{0}`, `{1}` ... replaced by [args]. Use it
/// for a sentence that carries a number or a name.
String trArgs(BuildContext context, String key, List<String> args) {
  var value = tr(context, key);
  for (var index = 0; index < args.length; index++) {
    value = value.replaceAll('{$index}', args[index]);
  }
  return value;
}

const Map<String, List<String>> _strings = <String, List<String>>{
  ...appStringsAD,
  ...appStringsEL,
  ...appStringsMR,
  ...appStringsSZ,
};
