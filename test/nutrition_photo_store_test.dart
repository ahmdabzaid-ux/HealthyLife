import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/nutrition_photo_store.dart';

/// The meal photo is copied out of the camera's temporary folder before its
/// path is saved, so the picture survives the system clearing that folder.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('plugins.flutter.io/path_provider');
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory docs;
  late Directory camera;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('meal_docs');
    camera = await Directory.systemTemp.createTemp('meal_camera');
    messenger.setMockMethodCallHandler(
      channel,
      (MethodCall call) async => docs.path,
    );
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    for (final Directory dir in <Directory>[docs, camera]) {
      if (dir.existsSync()) await dir.delete(recursive: true);
    }
  });

  File sourceFile(String name) {
    final File file = File('${camera.path}/$name');
    file.writeAsBytesSync(<int>[1, 2, 3, 4]);
    return file;
  }

  test('the photo is copied into the app folder and the copy is returned', () async {
    const NutritionPhotoStore store = NutritionPhotoStore();
    final File source = sourceFile('meal.png');

    final String? saved = await store.save(source.path);

    expect(saved, isNotNull);
    expect(saved, startsWith('${docs.path}/nutrition_photos/'));
    expect(File(saved!).existsSync(), isTrue);
    expect(File(saved).readAsBytesSync(), <int>[1, 2, 3, 4]);
    expect(source.existsSync(), isTrue, reason: 'the camera file is left alone');
  });

  test('the extension is kept, in lower case', () async {
    const NutritionPhotoStore store = NutritionPhotoStore();

    final String? png = await store.save(sourceFile('meal.PNG').path);
    final String? jpeg = await store.save(sourceFile('meal.jpeg').path);
    final String? heic = await store.save(sourceFile('meal.heic').path);

    expect(png, endsWith('.png'));
    expect(jpeg, endsWith('.jpeg'));
    expect(heic, endsWith('.heic'));
  });

  test('a file with no usable extension is stored as a jpg', () async {
    const NutritionPhotoStore store = NutritionPhotoStore();

    final String? noDot = await store.save(sourceFile('meal').path);
    final String? longExtension = await store.save(
      sourceFile('meal.somethinglong').path,
    );

    expect(noDot, endsWith('.jpg'));
    expect(longExtension, endsWith('.jpg'));
  });

  test('every saved photo gets its own file in the app folder', () async {
    const NutritionPhotoStore store = NutritionPhotoStore();

    final String? first = await store.save(sourceFile('a.png').path);
    final String? second = await store.save(sourceFile('b.jpg').path);

    expect(first, isNotNull);
    expect(second, isNotNull);
    expect(first, isNot(second));
    expect(File(first!).existsSync(), isTrue);
    expect(File(second!).existsSync(), isTrue);
  });

  test('a missing source is reported as null instead of throwing', () async {
    const NutritionPhotoStore store = NutritionPhotoStore();

    expect(await store.save('${camera.path}/not_there.jpg'), isNull);
  });

  test('no app folder at all is reported as null instead of throwing', () async {
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      throw MissingPluginException('no path provider');
    });
    const NutritionPhotoStore store = NutritionPhotoStore();

    expect(await store.save(sourceFile('meal.png').path), isNull);
  });
}
