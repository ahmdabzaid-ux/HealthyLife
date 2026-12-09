/// The password rules the app enforces, in one place.
///
/// Sign-up and the change-password form both read them from here, so the two
/// cannot drift apart and a rule only has to change once.
class PasswordPolicy {
  PasswordPolicy._();

  /// The shortest password the app accepts.
  static const int minLength = 8;

  /// The special characters a password may use.
  static final RegExp specialCharacters = RegExp(
    r'[!@#$%^&*(),.?":{}|<>_\-+\[\]\\/;=~`]',
  );

  static final RegExp _upper = RegExp(r'[A-Z]');
  static final RegExp _whitespace = RegExp(r'\s');

  /// The first rule [password] breaks, as one of the keys below, or null when
  /// it passes.
  static String? violation(String password) {
    if (password.length < minLength) return tooShort;
    if (!_upper.hasMatch(password)) return needsUppercase;
    if (!specialCharacters.hasMatch(password)) return needsSpecial;
    if (_whitespace.hasMatch(password)) return hasSpace;
    return null;
  }

  static bool isSatisfied(String password) => violation(password) == null;

  static const String tooShort = 'passwordMin';
  static const String needsUppercase = 'passwordUpper';
  static const String needsSpecial = 'passwordSpecial';
  static const String hasSpace = 'passwordNoSpace';
}
