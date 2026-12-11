import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/profile_photo_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The profile photo on disk: one file per account, and the stored path that
/// points at it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('plugins.flutter.io/path_provider');
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory docs;
  late Directory camera;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('profile_docs');
    camera = await Directory.systemTemp.createTemp('profile_camera');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AccountScope.set('acc_a');
    messenger.setMockMethodCallHandler(
      channel,
      (MethodCall call) async => docs.path,
    );
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    AccountScope.set(null);
    for (final Directory dir in <Directory>[docs, camera]) {
      if (dir.existsSync()) await dir.delete(recursive: true);
    }
  });

  File photo(String name) {
    final File file = File('${camera.path}/$name');
    file.writeAsBytesSync(<int>[9, 9, 9]);
    return file;
  }

  group('names', () {
    test('only the extensions the app can show are kept', () {
      expect(ProfilePhotoStore.extensionOf('/x/a.png'), 'png');
      expect(ProfilePhotoStore.extensionOf('/x/a.JPEG'), 'jpeg');
      expect(ProfilePhotoStore.extensionOf('/x/a.heic'), 'heic');
      expect(ProfilePhotoStore.extensionOf('/x/a.gif'), 'jpg');
      expect(ProfilePhotoStore.extensionOf('/x/a.'), 'jpg');
      expect(ProfilePhotoStore.extensionOf('/x/a'), 'jpg');
    });

    test('the file name carries the account and nothing unsafe', () {
      expect(ProfilePhotoStore.fileNameFor('acc_a'), 'healthylife_profile_acc_a');
      expect(
        ProfilePhotoStore.fileNameFor('a/b c@d'),
        'healthylife_profile_a_b_c_d',
      );
    });

    test('the stored path is the account own key', () {
      expect(
        ProfilePhotoStore.storageKey,
        'healthylife_profile_image_path@acc_a',
      );

      AccountScope.set('acc_b');
      expect(
        ProfilePhotoStore.storageKey,
        'healthylife_profile_image_path@acc_b',
      );
    });
  });

  group('save', () {
    test('a photo needs a signed-in account', () async {
      AccountScope.set(null);

      await expectLater(
        ProfilePhotoStore.save(photo('me.png').path),
        throwsStateError,
      );
    });

    test('the photo is copied under the account name and its path is stored', () async {
      final File saved = await ProfilePhotoStore.save(photo('me.png').path);

      expect(saved.path, '${docs.path}/healthylife_profile_acc_a.png');
      expect(saved.existsSync(), isTrue);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString('healthylife_profile_image_path@acc_a'),
        saved.path,
      );
    });

    test('a second photo replaces the first instead of piling up', () async {
      final File first = await ProfilePhotoStore.save(photo('one.png').path);
      final File second = await ProfilePhotoStore.save(photo('two.jpg').path);

      expect(first.existsSync(), isFalse);
      expect(second.existsSync(), isTrue);
      expect(
        docs.listSync().whereType<File>().where(
          (File file) => file.path.contains('healthylife_profile_acc_a'),
        ),
        hasLength(1),
      );
    });

    test('two accounts keep their own picture', () async {
      final File mine = await ProfilePhotoStore.save(photo('me.png').path);
      AccountScope.set('acc_b');
      final File theirs = await ProfilePhotoStore.save(photo('them.png').path);

      expect(mine.existsSync(), isTrue);
      expect(theirs.existsSync(), isTrue);
      expect(mine.path, isNot(theirs.path));
    });
  });

  group('load', () {
    test('nothing stored means no photo', () async {
      expect(await ProfilePhotoStore.load(), isNull);
    });

    test('a saved photo comes back', () async {
      final File saved = await ProfilePhotoStore.save(photo('me.png').path);

      expect((await ProfilePhotoStore.load())?.path, saved.path);
    });

    test('a path whose file was removed reads as no photo', () async {
      final File saved = await ProfilePhotoStore.save(photo('me.png').path);
      saved.deleteSync();

      expect(await ProfilePhotoStore.load(), isNull);
    });
  });

  group('delete', () {
    test('deleting the current photo removes the file and the path', () async {
      final File saved = await ProfilePhotoStore.save(photo('me.png').path);

      await ProfilePhotoStore.deleteCurrent();

      expect(saved.existsSync(), isFalse);
      expect(await ProfilePhotoStore.load(), isNull);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('healthylife_profile_image_path@acc_a'), isFalse);
    });

    test('deleting an account photo works while another account is signed in', () async {
      final File mine = await ProfilePhotoStore.save(photo('me.png').path);
      AccountScope.set('acc_b');

      await ProfilePhotoStore.deleteForAccount('acc_a');

      expect(mine.existsSync(), isFalse);
    });

    test('the old shared file is removed and the account files are kept', () async {
      final File legacy = File('${docs.path}/healthylife_profile.jpg')
        ..writeAsBytesSync(<int>[1]);
      final File mine = await ProfilePhotoStore.save(photo('me.png').path);

      await ProfilePhotoStore.deleteLegacySharedFiles();

      expect(legacy.existsSync(), isFalse);
      expect(mine.existsSync(), isTrue);
    });

    test('a device with no documents directory still deletes the account', () async {
      messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
        throw MissingPluginException('no path provider');
      });

      await ProfilePhotoStore.deleteForAccount('acc_a');
      await ProfilePhotoStore.deleteLegacySharedFiles();
      await ProfilePhotoStore.deleteCurrent();
    });
  });
}
