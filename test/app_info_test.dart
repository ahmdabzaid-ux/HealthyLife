import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/app/app_info.dart';

void main() {
  test('the name is the one shown to the user', () {
    expect(AppInfo.name, 'HealthyLife');
  });

  test('the version in About matches pubspec.yaml', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    final Match? match = RegExp(
      r'^version:\s*(\S+)',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec.yaml has no version line');

    final List<String> parts = match!.group(1)!.split('+');
    final String expected = parts.length == 2
        ? '${parts[0]} (${parts[1]})'
        : parts[0];
    expect(AppInfo.version, expected);
  });

  test('both descriptions are written, and the Arabic one is Arabic', () {
    expect(AppInfo.descriptionEn, contains('HealthyLife'));
    expect(AppInfo.descriptionAr, contains('HealthyLife'));
    expect(
      RegExp(r'[\u0600-\u06FF]').hasMatch(AppInfo.descriptionAr),
      isTrue,
      reason: 'the Arabic description must actually be in Arabic',
    );
    expect(AppInfo.descriptionEn, isNot(AppInfo.descriptionAr));
  });
}
