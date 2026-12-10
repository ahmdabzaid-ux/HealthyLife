import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AccountScope.set(null);
  });

  tearDown(() => AccountScope.set(null));

  test('a fresh install has not finished the profile', () async {
    expect(await ProfileStore.isComplete(), isFalse);
  });

  test('the answer is remembered after it is set', () async {
    await ProfileStore.setComplete(true);
    expect(await ProfileStore.isComplete(), isTrue);

    await ProfileStore.setComplete(false);
    expect(await ProfileStore.isComplete(), isFalse);
  });

  test('the flag is stored per account, not in the shared namespace', () async {
    AccountScope.set('acc_a');
    await ProfileStore.setComplete(true);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('demo_profile_complete@acc_a'), isTrue);
    expect(prefs.containsKey('demo_profile_complete'), isFalse);

    AccountScope.set('acc_b');
    expect(await ProfileStore.isComplete(), isFalse);

    AccountScope.set('acc_a');
    expect(await ProfileStore.isComplete(), isTrue);
  });
}
