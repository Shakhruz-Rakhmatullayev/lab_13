import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

export 'package:image_picker/image_picker.dart' show ImageSource;

class MediaException implements Exception {
  const MediaException(this.message, {this.openSettings = false});

  final String message;

  /// True when only the system Settings page can fix it ("Don't ask again").
  final bool openSettings;

  @override
  String toString() => message;
}

/// Camera / gallery access through `image_picker`, with the camera permission
/// checked first through `permission_handler`.
class MediaService {
  MediaService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Returns the path of the picked photo, or null if the user cancelled.
  ///
  /// Photos are compressed on the device: JPEG quality 80 and at most
  /// 1080 px wide, so a 12 MP shot (~4 MB) becomes a few hundred KB.
  Future<String?> pickPhoto(ImageSource source) async {
    if (source == ImageSource.camera) await _ensureCameraPermission();
    // The gallery needs no runtime permission: Android 13+ and iOS 14+
    // show the system photo picker, which runs outside the app.
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1080,
      );
      return file?.path;
    } on Exception catch (e) {
      throw MediaException('Could not open the ${source.name}: $e');
    }
  }

  Future<void> _ensureCameraPermission() async {
    var status = await Permission.camera.status;
    if (status.isDenied) status = await Permission.camera.request();
    if (status.isGranted || status.isLimited) return;
    if (status.isPermanentlyDenied || status.isRestricted) {
      throw const MediaException(
        'Camera access is blocked. Allow it in Settings.',
        openSettings: true,
      );
    }
    throw const MediaException('Camera permission was denied.');
  }

  /// image_picker writes into a temp/cache folder the OS may wipe. Copy the
  /// photo into the app's documents folder so the diary works offline later.
  Future<String> keep(String tempPath) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/photo_diary');
    await dir.create(recursive: true);
    final ext = tempPath.contains('.') ? tempPath.split('.').last : 'jpg';
    final target = '${dir.path}/${DateTime.now().microsecondsSinceEpoch}.$ext';
    return (await File(tempPath).copy(target)).path;
  }

  Future<void> delete(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  Future<bool> openSettings() => openAppSettings();
}
