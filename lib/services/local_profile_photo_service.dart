import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps a signed-in user's profile image in this app installation's documents.
class LocalProfilePhotoService {
  static const _directoryName = 'profile_photos';
  static const _preferencePrefix = 'local_profile_photo_path_';

  Future<String?> photoPathFor(String uid) async {
    final preferences = await SharedPreferences.getInstance();
    final path = preferences.getString('$_preferencePrefix$uid');
    if (path == null || path.isEmpty || !await File(path).exists()) {
      if (path != null) {
        await preferences.remove('$_preferencePrefix$uid');
      }
      return null;
    }
    return path;
  }

  /// Copies [imageFile] into app documents, then persists its path.
  /// The previous image is removed only after the replacement is safely saved.
  Future<String> savePhoto({
    required String uid,
    required XFile imageFile,
  }) async {
    final source = File(imageFile.path);
    if (!await source.exists()) {
      throw const FileSystemException(
        'The selected image is no longer available.',
      );
    }
    final length = await source.length();
    if (length == 0) {
      throw const FormatException('The selected image is empty.');
    }
    if (length > 5 * 1024 * 1024) {
      throw const FormatException('The selected image exceeds 5 MB.');
    }

    final extension = _supportedExtension(imageFile.name);
    final documents = await getApplicationDocumentsDirectory();
    final photoDirectory = Directory('${documents.path}/$_directoryName');
    await photoDirectory.create(recursive: true);

    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final destination = File(
      '${photoDirectory.path}/${uid}_$timestamp.$extension',
    );
    final previousPath = await photoPathFor(uid);

    try {
      await source.copy(destination.path);
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(
        '$_preferencePrefix$uid',
        destination.path,
      );
      if (!saved) {
        throw const FileSystemException(
          'Could not save the profile photo path.',
        );
      }
    } catch (_) {
      if (await destination.exists()) {
        await destination.delete();
      }
      rethrow;
    }

    if (previousPath != null && previousPath != destination.path) {
      try {
        await File(previousPath).delete();
      } on FileSystemException catch (error) {
        debugPrint('Could not remove replaced local profile photo: $error');
      }
    }
    return destination.path;
  }

  Future<void> removePhoto(String uid) async {
    final preferences = await SharedPreferences.getInstance();
    final path = preferences.getString('$_preferencePrefix$uid');
    await preferences.remove('$_preferencePrefix$uid');
    if (path == null || path.isEmpty) return;
    try {
      await File(path).delete();
    } on FileSystemException catch (error) {
      debugPrint('Could not delete local profile photo: $error');
    }
  }

  String _supportedExtension(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    if (extension == 'jpg' || extension == 'jpeg') return 'jpg';
    if (extension == 'png') return 'png';
    if (extension == 'webp') return 'webp';
    throw const FormatException('Choose a JPG, PNG, or WebP image.');
  }
}
