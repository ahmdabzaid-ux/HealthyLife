import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'app_feedback.dart';

/// Copies a photo taken for a meal into the app's own folder.
///
/// The camera hands back a file in a temporary folder that the system can
/// clear, so the picture is copied before the path is stored on the entry.
class NutritionPhotoStore {
  const NutritionPhotoStore();

  /// Returns the stored path, or null when the copy fails. A failure is not
  /// fatal: the entry is still saved, just without the photo.
  Future<String?> save(String sourcePath) async {
    try {
      final documents = await getApplicationDocumentsDirectory();
      final folder = Directory('${documents.path}/nutrition_photos');
      if (!await folder.exists()) await folder.create(recursive: true);
      final name =
          'meal_${DateTime.now().millisecondsSinceEpoch}${_extension(sourcePath)}';
      final target = File('${folder.path}/$name');
      await File(sourcePath).copy(target.path);
      return target.path;
    } catch (error) {
      AppLog.warn('lib/services/nutrition_photo_store.dart', error);
      return null;
    }
  }

  String _extension(String path) {
    final dot = path.lastIndexOf('.');
    final slash = path.lastIndexOf(Platform.pathSeparator);
    if (dot <= slash || dot == path.length - 1) return '.jpg';
    final extension = path.substring(dot).toLowerCase();
    return extension.length <= 5 ? extension : '.jpg';
  }
}
