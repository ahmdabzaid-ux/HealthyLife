import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Words that belong to the Egyptian dialect, not to the simplified Modern
/// Standard Arabic the interface uses. A string that brings one back would
/// mix the two tones again, so this test fails on it.
const Set<String> _colloquial = <String>{
  'مش',
  'لسه',
  'لسة',
  'مفيش',
  'عشان',
  'علشان',
  'ده',
  'دي',
  'دول',
  'كده',
  'كدا',
  'اللي',
  'بتاع',
  'بتاعة',
  'خلاص',
  'بقى',
  'بقا',
  'تاني',
  'عايز',
  'عاوز',
  'عايزة',
  'دلوقتي',
  'برضو',
  'كمان',
  'حاجة',
  'فيه',
  'شغال',
  'أكتر',
  'كام',
  'ينفع',
  'جاي',
  'طالع',
  'مية',
  'كوباية',
  'اتحفظ',
  'اتفتحت',
  'محتاج',
  'محتاجة',
  'محتاجين',
  'إيه',
  'ليه',
  'فين',
  'امتى',
  'هيشتغل',
  'هتظهر',
  'هيظهر',
  'هيتسجل',
  'هيتحفظ',
  'هيفضل',
  'هتوصل',
  'هتكون',
  'هتقدر',
  'خلينا',
  'بيتجهز',
  'بتتحفظ',
  'بيقول',
  'بتقول',
  'عايزين',
  'ماشي',
  'طيب',
  'أهو',
  'خالص',
  'أوي',
  'دلوقت',
  'برضه',
};

/// A whole Arabic word inside a Dart string literal.
final RegExp _arabicWord = RegExp('[\u0621-\u064A]+');
final RegExp _quoted = RegExp(r"'([^'\\\n]*)'");

void main() {
  test('no Egyptian dialect words are left in the interface text', () {
    final List<String> violations = <String>[];
    final List<File> files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File file) => file.path.endsWith('.dart'))
        .toList();

    for (final File file in files) {
      final List<String> lines = file.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        final String line = lines[i].trimLeft();
        if (line.startsWith('//')) continue;
        for (final RegExpMatch literal in _quoted.allMatches(lines[i])) {
          for (final RegExpMatch word in _arabicWord.allMatches(
            literal.group(1)!,
          )) {
            if (_colloquial.contains(word.group(0))) {
              violations.add('${file.path}:${i + 1}: ${word.group(0)}');
            }
          }
        }
      }
    }

    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
