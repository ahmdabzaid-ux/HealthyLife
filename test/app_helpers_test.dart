import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/app/app_locale.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/nutrition_photo_store.dart';
import 'package:healthylife/services/profile_photo_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The small helpers the screens lean on: the language choice, the profile
/// photo file and the meal photo copy.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temp;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AccountScope.set(null);
    AppLocale.current.value = const Locale('en');
    temp = await Directory.systemTemp.createTemp('healthylife_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall call) async => temp.path,
        );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          null,
        );
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  group('the language choice', () {
    test('English is the default', () async {
      await AppLocale.load();

      expect(AppLocale.current.value.languageCode, 'en');
    });

    test('a saved language is read back', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'app_language': 'ar',
      });

      await AppLocale.load();

      expect(AppLocale.current.value.languageCode, 'ar');
    });

    test('setting a language stores it and switches the notifier', () async {
      await AppLocale.set(const Locale('ar'));

      expect(AppLocale.current.value.languageCode, 'ar');
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_language'), 'ar');
    });

    test('a language the app does not speak falls back to English', () async {
      await AppLocale.set(const Locale('fr'));

      expect(AppLocale.current.value.languageCode, 'en');
    });

    test('toggling goes from one language to the other', () async {
      await AppLocale.set(const Locale('en'));

      await AppLocale.toggle();
      expect(AppLocale.current.value.languageCode, 'ar');

      await AppLocale.toggle();
      expect(AppLocale.current.value.languageCode, 'en');
    });

    test('a signed-in account keeps its own language', () async {
      AccountScope.set('account-a');
      await AppLocale.set(const Locale('ar'));

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_language@account-a'), 'ar');
      expect(prefs.getString('app_language'), isNull);
    });
  });

  group('the profile photo', () {
    Future<String> sourcePhoto() async {
      final File file = File('${temp.path}/picked.png');
      await file.writeAsBytes(<int>[1, 2, 3, 4]);
      return file.path;
    }

    test('the extension is read, and anything unknown becomes jpg', () {
      expect(ProfilePhotoStore.extensionOf('/tmp/a.png'), 'png');
      expect(ProfilePhotoStore.extensionOf('/tmp/a.JPEG'), 'jpeg');
      expect(ProfilePhotoStore.extensionOf('/tmp/a.txt'), 'jpg');
      expect(ProfilePhotoStore.extensionOf('/tmp/noextension'), 'jpg');
    });

    test('there is no photo before one is saved', () async {
      AccountScope.set('account-a');

      expect(await ProfilePhotoStore.load(), isNull);
    });

    test('a photo is copied in and found again', () async {
      AccountScope.set('account-a');
      final String source = await sourcePhoto();

      final File saved = await ProfilePhotoStore.save(source);

      expect(await saved.exists(), isTrue);
      expect(saved.path, contains(temp.path));
      final File? loaded = await ProfilePhotoStore.load();
      expect(loaded, isNotNull);
      expect(loaded!.path, saved.path);
    });

    test('saving a photo needs a signed-in account', () async {
      final String source = await sourcePhoto();

      await expectLater(
        ProfilePhotoStore.save(source),
        throwsA(isA<StateError>()),
      );
    });

    test('deleting the current photo removes the file and the record', () async {
      AccountScope.set('account-a');
      final File saved = await ProfilePhotoStore.save(await sourcePhoto());

      await ProfilePhotoStore.deleteCurrent();

      expect(await saved.exists(), isFalse);
      expect(await ProfilePhotoStore.load(), isNull);
    });

    test('deleting for an account removes its photo', () async {
      AccountScope.set('account-a');
      final File saved = await ProfilePhotoStore.save(await sourcePhoto());

      await ProfilePhotoStore.deleteForAccount('account-a');

      expect(await saved.exists(), isFalse);
    });

    test('a recorded path whose file is gone reads as no photo', () async {
      AccountScope.set('account-a');
      final File saved = await ProfilePhotoStore.save(await sourcePhoto());
      await saved.delete();

      expect(await ProfilePhotoStore.load(), isNull);
    });
  });

  group('the meal photo', () {
    test('a photo is copied into the app folder', () async {
      final File source = File('${temp.path}/meal.jpg');
      await source.writeAsBytes(<int>[9, 9, 9]);

      final String? stored = await const NutritionPhotoStore().save(
        source.path,
      );

      expect(stored, isNotNull);
      expect(await File(stored!).exists(), isTrue);
      expect(stored, contains('nutrition_photos'));
    });

    test('a missing source file gives null instead of throwing', () async {
      final String? stored = await const NutritionPhotoStore().save(
        '${temp.path}/not-there.jpg',
      );

      expect(stored, isNull);
    });
  });
}
