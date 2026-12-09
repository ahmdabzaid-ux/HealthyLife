import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/app/app_strings.dart';
import 'package:healthylife/app/app_strings_a_d.dart';
import 'package:healthylife/app/app_strings_e_l.dart';
import 'package:healthylife/app/app_strings_m_r.dart';
import 'package:healthylife/app/app_strings_s_z.dart';

/// The four parts, merged the same way app_strings.dart merges them.
final Map<String, List<String>> _all = <String, List<String>>{
  ...appStringsAD,
  ...appStringsEL,
  ...appStringsMR,
  ...appStringsSZ,
};

final RegExp _arabicIndic = RegExp('[٠-٩۰-۹]');
final RegExp _placeholder = RegExp(r'\{\d+\}');

/// Keys whose Arabic text still carries Arabic-Indic digits, while every other
/// number in the app is written in Latin digits. Recorded, not fixed here:
/// changing visible text is a separate decision. See the review report.
/// Keys whose Arabic text may still print Arabic-Indic digits.
///
/// This listed the two water tooltips. They were a bug and were fixed, so the
/// list is empty: no Arabic string may bring Arabic-Indic digits back.
const Set<String> _arabicDigitKeys = <String>{};

Set<String> _placeholders(String value) =>
    _placeholder.allMatches(value).map((Match m) => m.group(0)!).toSet();

/// Every literal key the screens look up, read from the source.
Set<String> _keysUsedInCode() {
  final RegExp lookup = RegExp(
    r"\btr(?:Args)?\(\s*[A-Za-z_][\w.]*\s*,\s*'([^']+)'",
  );
  final Set<String> keys = <String>{};
  for (final FileSystemEntity entity in Directory(
    'lib',
  ).listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    if (entity.path.contains('app_strings')) continue;
    final String source = entity.readAsStringSync();
    for (final RegExpMatch match in lookup.allMatches(source)) {
      keys.add(match.group(1)!);
    }
  }
  return keys;
}

void main() {
  group('the string table', () {
    test('every part keeps every key when the four are merged', () {
      expect(
        appStringsAD.length + appStringsEL.length + appStringsMR.length +
            appStringsSZ.length,
        _all.length,
        reason: 'two parts define the same key, so one silently wins',
      );
      expect(_all.length, greaterThan(900));
    });

    test('every key has an English and an Arabic value', () {
      final List<String> broken = <String>[];
      for (final MapEntry<String, List<String>> entry in _all.entries) {
        if (entry.value.length != 2) {
          broken.add('${entry.key}: ${entry.value.length} values');
          continue;
        }
        if (entry.value[0].trim().isEmpty) broken.add('${entry.key}: no English');
        if (entry.value[1].trim().isEmpty) broken.add('${entry.key}: no Arabic');
      }
      expect(broken, isEmpty);
    });

    test('a sentence keeps the same placeholders in both languages', () {
      final List<String> broken = <String>[];
      for (final MapEntry<String, List<String>> entry in _all.entries) {
        if (entry.value.length != 2) continue;
        final Set<String> english = _placeholders(entry.value[0]);
        final Set<String> arabic = _placeholders(entry.value[1]);
        if (english.length != arabic.length ||
            english.difference(arabic).isNotEmpty) {
          broken.add('${entry.key}: $english / $arabic');
        }
      }
      expect(broken, isEmpty);
    });

    test('Arabic text uses the same Latin digits as the rest of the app', () {
      final Set<String> offenders = <String>{};
      for (final MapEntry<String, List<String>> entry in _all.entries) {
        if (entry.value.length != 2) continue;
        if (_arabicIndic.hasMatch(entry.value[1])) offenders.add(entry.key);
      }
      expect(
        offenders,
        _arabicDigitKeys,
        reason: 'a new Arabic string brought Arabic-Indic digits back',
      );
    });

    test('no key is empty or padded', () {
      final List<String> broken = <String>[];
      for (final String key in _all.keys) {
        if (key.trim().isEmpty) broken.add('empty key');
        if (key != key.trim()) broken.add('padded key: "$key"');
      }
      expect(broken, isEmpty);
    });
  });

  test('every key the screens look up exists', () {
    final Set<String> used = _keysUsedInCode();
    final List<String> missing = used
        .where((String key) => !_all.containsKey(key))
        .toList()
      ..sort();

    expect(used.length, greaterThan(500), reason: 'the scan found no keys');
    expect(
      missing,
      isEmpty,
      reason: 'a missing key is printed as its own name on screen',
    );
  });

  group('lookup', () {
    testWidgets('tr picks the language and returns the key when it is unknown', (
      WidgetTester tester,
    ) async {
      late BuildContext context;
      Widget app(String code) => MaterialApp(
        key: ValueKey<String>(code),
        locale: Locale(code),
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        home: Builder(
          builder: (BuildContext inner) {
            context = inner;
            return const SizedBox.shrink();
          },
        ),
      );

      await tester.pumpWidget(app('en'));
      await tester.pumpAndSettle();
      expect(tr(context, 'save'), 'Save');
      expect(tr(context, 'notARealKey'), 'notARealKey');

      await tester.pumpWidget(app('ar'));
      await tester.pumpAndSettle();
      expect(tr(context, 'save'), 'حفظ');
      expect(tr(context, 'notARealKey'), 'notARealKey');
    });

    testWidgets('trArgs fills the numbered placeholders', (
      WidgetTester tester,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const <LocalizationsDelegate<Object>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
          home: Builder(
            builder: (BuildContext inner) {
              context = inner;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The first key that carries a placeholder, whatever it is.
      final MapEntry<String, List<String>> withPlaceholder = _all.entries
          .firstWhere(
            (MapEntry<String, List<String>> entry) =>
                _placeholders(entry.value[0]).isNotEmpty,
          );
      final String filled = trArgs(
        context,
        withPlaceholder.key,
        <String>['7', '8', '9'],
      );

      expect(filled.contains('{0}'), isFalse, reason: filled);
      expect(filled.contains('{1}'), isFalse, reason: filled);
      expect(filled.contains('7'), isTrue, reason: filled);
    });
  });
}
