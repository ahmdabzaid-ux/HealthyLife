/// TEMPORARY FRONTEND DEMO ONLY.
/// This class simulates success so the navigation can be tested before the
/// backend API is ready. It does not authenticate users and stores no password.
/// Replace this class with real API calls agreed with the backend team before release.
class DemoAuthService {
  DemoAuthService._();

  static Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return email.trim().isNotEmpty && password.isNotEmpty;
  }

  static Future<bool> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return firstName.trim().isNotEmpty &&
        lastName.trim().isNotEmpty &&
        email.trim().isNotEmpty &&
        password.isNotEmpty;
  }
}
