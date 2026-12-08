import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_scope.dart';
import 'app_feedback.dart';

/// The profile photo on disk, one file per account.
///
/// The photo used to be a single file with a fixed name, so the second account
/// on a device overwrote the first account's picture while the first account's
/// stored path still pointed at the same file. The file name now carries the
/// account id, and deleting an account deletes its picture.
///
/// The path is stored under the same preference key the screens already read,
/// so a screen only has to call [save] instead of copying the file itself.
class ProfilePhotoStore {
  ProfilePhotoStore._();

  static const String _pathKey = 'healthylife_profile_image_path';
  static const String _legacyFileName = 'healthylife_profile';
  static const Set<String> _allowedExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
    'heif',
  };

  /// Preference key that holds the current account's photo path.
  static String get storageKey => AccountScope.key(_pathKey);

  static String _safeAccountId(String accountId) =>
      accountId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

  /// Base name of the file that belongs to [accountId], without extension.
  static String fileNameFor(String accountId) =>
      '${_legacyFileName}_${_safeAccountId(accountId)}';

  static String extensionOf(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return 'jpg';
    final extension = path.substring(dot + 1).toLowerCase();
    return _allowedExtensions.contains(extension) ? extension : 'jpg';
  }

  /// The photo file of the signed-in account, or null when there is none.
  static Future<File?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final path = preferences.getString(storageKey);
    if (path == null || path.isEmpty) return null;
    final file = File(path);
    return await file.exists() ? file : null;
  }

  /// Copies [sourcePath] into the app's documents directory under the signed-in
  /// account's name, records the path and removes the account's previous file.
  ///
  /// Returns the stored file.
  static Future<File> save(String sourcePath) async {
    final accountId = AccountScope.accountId;
    if (accountId == null) {
      throw StateError('A profile photo needs a signed-in account.');
    }
    final directory = await getApplicationDocumentsDirectory();
    final separator = Platform.pathSeparator;
    final target = File(
      '${directory.path}$separator'
      '${fileNameFor(accountId)}.${extensionOf(sourcePath)}',
    );
    await _deleteMatching(directory, fileNameFor(accountId));
    final saved = await File(sourcePath).copy(target.path);

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(storageKey, saved.path);
    return saved;
  }

  /// Deletes the signed-in account's photo and forgets its path.
  static Future<void> deleteCurrent() async {
    final accountId = AccountScope.accountId;
    final preferences = await SharedPreferences.getInstance();
    final path = preferences.getString(storageKey);
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
    await preferences.remove(storageKey);
    if (accountId != null) await _deleteFilesFor(accountId);
  }

  /// Deletes the photo that belongs to [accountId]. Called while deleting an
  /// account, so it must not depend on the account still being signed in.
  static Future<void> deleteForAccount(String accountId) async {
    final preferences = await SharedPreferences.getInstance();
    final path = preferences.getString('$_pathKey@$accountId');
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
    await _deleteFilesFor(accountId);
  }

  /// Removes the fixed-name file older versions of the app wrote.
  ///
  /// The name was shared by every account, so it cannot be attributed to one
  /// and is only removed when an account is deleted.
  static Future<void> deleteLegacySharedFiles() async {
    final directory = await _documentsDirectory();
    if (directory == null) return;
    await _deleteMatching(directory, _legacyFileName, exactBaseName: true);
  }

  static Future<void> _deleteFilesFor(String accountId) async {
    final directory = await _documentsDirectory();
    if (directory == null) return;
    await _deleteMatching(directory, fileNameFor(accountId));
  }

  /// Null when the platform cannot answer (unit tests, a broken provider).
  /// Losing the directory must never break account deletion.
  static Future<Directory?> _documentsDirectory() async {
    try {
      return await getApplicationDocumentsDirectory();
    } catch (error) {
      AppLog.warn('lib/services/profile_photo_store.dart', error);
      return null;
    }
  }

  static Future<void> _deleteMatching(
    Directory directory,
    String baseName, {
    bool exactBaseName = false,
  }) async {
    if (!await directory.exists()) return;
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      final dot = name.lastIndexOf('.');
      final stem = dot < 0 ? name : name.substring(0, dot);
      final matches = exactBaseName
          ? stem == baseName && _allowedExtensions.contains(extensionOf(name))
          : stem == baseName;
      if (matches) await entity.delete();
    }
  }
}
