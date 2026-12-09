import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/auth/password_policy.dart';

void main() {
  group('PasswordPolicy', () {
    test('accepts a password that meets every rule', () {
      expect(PasswordPolicy.isSatisfied('Str0ng!pass'), isTrue);
      expect(PasswordPolicy.violation('Str0ng!pass'), isNull);
    });

    test('reports the first rule a password breaks', () {
      expect(PasswordPolicy.violation(''), PasswordPolicy.tooShort);
      expect(PasswordPolicy.violation('Ab!1'), PasswordPolicy.tooShort);
      // Exactly one character short of the minimum.
      expect(PasswordPolicy.violation('Abcde!1'), PasswordPolicy.tooShort);
      expect(PasswordPolicy.violation('lower!case1'), PasswordPolicy.needsUppercase);
      expect(PasswordPolicy.violation('NoSpecial123'), PasswordPolicy.needsSpecial);
      expect(PasswordPolicy.violation('With Space1!'), PasswordPolicy.hasSpace);
    });

    test('the shortest accepted password is exactly the minimum', () {
      final String eight = 'Abcde!1x';
      expect(eight.length, PasswordPolicy.minLength);
      expect(PasswordPolicy.isSatisfied(eight), isTrue);
    });

    test('a tab or a newline counts as whitespace', () {
      expect(PasswordPolicy.violation('Abc!1\txyz'), PasswordPolicy.hasSpace);
      expect(PasswordPolicy.violation('Abc!1\nxyz'), PasswordPolicy.hasSpace);
    });

    test('a backtick is an accepted special character', () {
      expect(PasswordPolicy.isSatisfied('Abcde1!`'), isTrue);
    });

    test('a long password with no special character is still refused', () {
      final String long = 'Aa1${'x' * 200}';
      expect(PasswordPolicy.violation(long), PasswordPolicy.needsSpecial);
    });

    test('Arabic letters are allowed and do not satisfy the uppercase rule', () {
      expect(PasswordPolicy.violation('كلمةسر1!'), PasswordPolicy.needsUppercase);
    });
  });
}
