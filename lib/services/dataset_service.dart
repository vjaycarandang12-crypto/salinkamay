import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';

class DatasetService {
  static const String rootFolderName = 'SALINKAMAY_DATASET';

  /// Gets the public directory where the dataset should be stored.
  /// Priority: Pictures/SALINKAMAY_DATASET
  /// Fallback: Documents/SALINKAMAY_DATASET
  Future<Directory?> getDatasetDirectory() async {
    if (!await _requestPermissions()) {
      debugPrint('Storage permissions denied');
      return null;
    }

    // On Android, the base public storage path is usually /storage/emulated/0/
    const String publicPath = '/storage/emulated/0';
    
    // Check Pictures folder first
    Directory targetDir = Directory(p.join(publicPath, 'Pictures', rootFolderName));
    
    try {
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }
      return targetDir;
    } catch (e) {
      debugPrint('Failed to create directory in Pictures, trying Documents: $e');
      // Fallback to Documents
      targetDir = Directory(p.join(publicPath, 'Documents', rootFolderName));
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }
      return targetDir;
    }
  }

  /// Ensures necessary permissions are granted for storage access.
  Future<bool> _requestPermissions() async {
    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      
      if (androidInfo.version.sdkInt >= 30) {
        // Android 11+ requires MANAGE_EXTERNAL_STORAGE for custom folders
        var status = await Permission.manageExternalStorage.status;
        if (!status.isGranted) {
          status = await Permission.manageExternalStorage.request();
        }
        return status.isGranted;
      } else {
        // Android 10 and below
        var status = await Permission.storage.status;
        if (!status.isGranted) {
          status = await Permission.storage.request();
        }
        return status.isGranted;
      }
    }
    return true; // Assume true for other platforms for now
  }

  /// Gets the directory for a specific sign.
  Future<Directory?> getSignDirectory(String sign) async {
    final rootDir = await getDatasetDirectory();
    if (rootDir == null) return null;

    final formattedSign = sign.replaceAll(' ', '_').toUpperCase();
    final signDir = Directory(p.join(rootDir.path, formattedSign));
    if (!await signDir.exists()) {
      await signDir.create(recursive: true);
    }
    return signDir;
  }

  /// Counts the number of images in a sign directory.
  Future<int> countImages(String sign) async {
    try {
      final signDir = await getSignDirectory(sign);
      if (signDir == null) return 0;
      
      final List<FileSystemEntity> files = signDir.listSync();
      return files.whereType<File>().where((file) => p.extension(file.path).toLowerCase() == '.png').length;
    } catch (e) {
      debugPrint('Error counting images: $e');
      return 0;
    }
  }

  /// Saves an image file to the corresponding sign directory in public storage.
  /// Returns the filename of the saved image.
  Future<String> saveImage(String sign, File imageFile) async {
    final signDir = await getSignDirectory(sign);
    if (signDir == null) throw Exception('Could not access storage directory');

    final count = await countImages(sign);
    final formattedSign = sign.replaceAll(' ', '_').toUpperCase();
    
    // Generate filename HELLO_0001.png
    final nextNumber = (count + 1).toString().padLeft(4, '0');
    final fileName = '${formattedSign}_$nextNumber.png';
    final targetPath = p.join(signDir.path, fileName);
    
    await imageFile.copy(targetPath);
    debugPrint('Image saved to public storage: $targetPath');
    
    return fileName;
  }

  /// Gets the latest captured image for a specific sign.
  Future<File?> getLatestImage(String sign) async {
    final signDir = await getSignDirectory(sign);
    if (signDir == null) return null;

    try {
      final List<FileSystemEntity> files = signDir.listSync();
      final pngFiles = files.whereType<File>().where((file) => p.extension(file.path).toLowerCase() == '.png').toList();
      
      if (pngFiles.isEmpty) return null;

      // Sort by filename to get the highest sequential number
      pngFiles.sort((a, b) => p.basename(a.path).compareTo(p.basename(b.path)));
      
      return pngFiles.last;
    } catch (e) {
      debugPrint('Error getting latest image: $e');
      return null;
    }
  }

  /// Deletes a specific image file.
  Future<bool> deleteImage(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error deleting image: $e');
      return false;
    }
  }
}
