import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:photo_manager/photo_manager.dart';
import 'package:whatsapp_status_saver/core/constants/app_constants.dart';
import 'package:whatsapp_status_saver/core/utils/file_utils.dart';
import 'package:whatsapp_status_saver/data/models/status_item.dart';

/// Repository for managing WhatsApp status files
class StatusRepository {
  /// Fetch all available WhatsApp statuses using MediaStore
  ///
  /// [directoryPath] - Optional direct path to WhatsApp status folder.
  /// If provided, uses fast direct file I/O. If null, uses MediaStore scanning.
  Future<List<StatusItem>> fetchWhatsAppStatuses({String? directoryPath}) async {
    // If a specific directory path is provided, use direct file I/O (much faster)
    if (directoryPath != null && directoryPath.isNotEmpty) {
      return fetchStatusesFromDirectory(directoryPath);
    }

    // Otherwise fall back to MediaStore scanning (legacy method)
    try {
      debugPrint('🔍 Using MediaStore to fetch statuses...');

      // Request permission
      final permission = await PhotoManager.requestPermissionExtend();
      if (!permission.isAuth) {
        debugPrint('❌ MediaStore permission not granted');
        debugPrint('📱 Please grant media permission in app settings');
        return [];
      }

      debugPrint('✅ MediaStore permission granted');

      // Get the WhatsApp status directory path
      final whatsappDirs = await _getWhatsAppStatusDirectories();
      if (whatsappDirs.isEmpty) {
        debugPrint('❌ WhatsApp status directory not found');
        return [];
      }

      final targetDir = whatsappDirs.first.path;
      debugPrint('📁 Target directory: $targetDir');

      final statuses = <StatusItem>[];

      // Fetch images from MediaStore
      try {
        final imageOptions = FilterOptionGroup(
          imageOption: const FilterOption(
            sizeConstraint: SizeConstraint(ignoreSize: true),
          ),
        );

        final imagePaths = await PhotoManager.getAssetPathList(
          type: RequestType.image,
          filterOption: imageOptions,
        );

        debugPrint('🖼️  Found ${imagePaths.length} image collections');

        for (final collection in imagePaths) {
          final assets = await collection.getAssetListRange(
            start: 0,
            end: await collection.assetCountAsync,
          );

          for (final asset in assets) {
            final file = await asset.file;
            if (file != null && file.path.contains(targetDir)) {
              try {
                final statusItem = StatusItem.fromFile(file);
                if (statusItem.isFileSizeValid) {
                  statuses.add(statusItem);
                  debugPrint('  ✓ Image: ${statusItem.fileName}');
                }
              } catch (e) {
                debugPrint('  ✗ Error: $e');
              }
            }
          }
        }
      } catch (e) {
        debugPrint('❌ Error fetching images: $e');
      }

      // Fetch videos from MediaStore
      try {
        final videoPaths = await PhotoManager.getAssetPathList(
          type: RequestType.video,
        );

        debugPrint('🎥 Found ${videoPaths.length} video collections');

        for (final collection in videoPaths) {
          final assets = await collection.getAssetListRange(
            start: 0,
            end: await collection.assetCountAsync,
          );

          for (final asset in assets) {
            final file = await asset.file;
            if (file != null && file.path.contains(targetDir)) {
              try {
                final statusItem = StatusItem.fromFile(file);
                if (statusItem.isFileSizeValid) {
                  statuses.add(statusItem);
                  debugPrint('  ✓ Video: ${statusItem.fileName}');
                }
              } catch (e) {
                debugPrint('  ✗ Error: $e');
              }
            }
          }
        }
      } catch (e) {
        debugPrint('❌ Error fetching videos: $e');
      }

      // Sort by creation date (newest first)
      statuses.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      debugPrint('🎉 Total statuses found via MediaStore: ${statuses.length}');

      if (statuses.isEmpty) {
        debugPrint('');
        debugPrint('⚠️  No statuses found via MediaStore.');
        debugPrint('💡 Make sure you have viewed some statuses in WhatsApp Business');
      }

      return statuses;
    } catch (e, stackTrace) {
      debugPrint('❌ Error fetching statuses via MediaStore: $e');
      debugPrint('Stack: $stackTrace');
      return [];
    }
  }

  /// Fetch statuses directly from a specific directory path
  /// This is much faster than MediaStore scanning as it bypasses the media store entirely
  ///
  /// [directoryPath] - Full path to WhatsApp .Statuses folder
  /// Example: /storage/emulated/0/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses
  Future<List<StatusItem>> fetchStatusesFromDirectory(String directoryPath) async {
    final stopwatch = Stopwatch()..start();
    debugPrint('⚡ Using direct file I/O from: $directoryPath');

    try {
      final directory = Directory(directoryPath);

      // Verify directory exists
      if (!await directory.exists()) {
        debugPrint('❌ Directory does not exist: $directoryPath');
        return [];
      }

      // List all files in the directory
      final entities = await directory.list().toList();
      debugPrint('📂 Found ${entities.length} files in directory');

      final statuses = <StatusItem>[];

      // Process each file
      for (final entity in entities) {
        if (entity is File && FileUtils.isSupportedFile(entity.path)) {
          try {
            final statusItem = StatusItem.fromFile(entity);
            if (statusItem.isFileSizeValid) {
              statuses.add(statusItem);
            }
          } catch (e) {
            debugPrint('  ✗ Error processing ${entity.path}: $e');
          }
        }
      }

      // Sort by creation date (newest first)
      statuses.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      stopwatch.stop();
      debugPrint('✅ Loaded ${statuses.length} statuses in ${stopwatch.elapsedMilliseconds}ms');

      if (statuses.isEmpty) {
        debugPrint('');
        debugPrint('⚠️  No statuses found in directory.');
        debugPrint('💡 Make sure you have viewed some statuses in WhatsApp Business');
      }

      return statuses;
    } catch (e, stackTrace) {
      debugPrint('❌ Error fetching statuses from directory: $e');
      debugPrint('Stack: $stackTrace');
      return [];
    }
  }

  /// Save status to app's StatusSaver directory
  /// Returns the path if saved successfully
  /// Returns 'ALREADY_SAVED' constant if file already exists
  /// Returns null if save failed
  Future<String?> saveStatus(StatusItem status) async {
    Directory? saveDir;

    try {
      saveDir = await _getSaveDirectory();

      if (saveDir == null) {
        debugPrint('❌ Could not create save directory');
        return null;
      }

      // Check if file is already saved (by filename + file size for accuracy)
      final existingPath = await _isAlreadySaved(status, saveDir);
      if (existingPath != null) {
        debugPrint('ℹ️  Status already saved: ${path.basename(existingPath)}');
        return 'ALREADY_SAVED:$existingPath';
      }

      // Generate unique filename to avoid overwrites
      final uniqueFileName = FileUtils.generateUniqueFileName(status.fileName);
      final savePath = path.join(saveDir.path, uniqueFileName);

      debugPrint('💾 Saving status to: $savePath');
      debugPrint('   Source: ${status.path}');

      // Copy file from WhatsApp to StatusSaver directory
      final originalFile = File(status.path);
      await originalFile.copy(savePath);

      // Register with MediaStore so file appears in gallery apps
      await _registerWithMediaStore(savePath, status.isVideo);

      debugPrint('✅ Status saved successfully: $savePath');
      return savePath;
    } catch (e) {
      debugPrint('❌ Error saving status: $e');
      debugPrint('   Save directory was: ${saveDir?.path}');
      return null;
    }
  }

  /// Check if status is already saved in the save directory
  /// Returns the existing file path if found, null otherwise
  /// Uses filename + file size comparison for accuracy
  Future<String?> _isAlreadySaved(StatusItem status, Directory saveDir) async {
    try {
      final sourceFile = File(status.path);
      if (!await sourceFile.exists()) return null;

      final sourceSize = await sourceFile.length();

      // List all files in save directory
      final entities = await saveDir.list().toList();

      for (final entity in entities) {
        if (entity is! File) continue;

        final existingFile = entity;
        final existingFileName = path.basename(existingFile.path);

        // Check 1: Same base filename (ignoring timestamp suffix)
        // Both "IMG.jpg" and "IMG_1234567890.jpg" will match
        if (_isSameBaseFile(status.fileName, existingFileName)) {
          // Check 2: Verify file size to confirm it's the same content
          final existingSize = await existingFile.length();
          if (sourceSize == existingSize) {
            debugPrint('🔍 Found duplicate: $existingFileName (size: $sourceSize bytes)');
            return existingFile.path;
          } else {
            debugPrint('⚠️  Same filename but different size: $existingFileName');
          }
        }
      }

      return null;
    } catch (e) {
      debugPrint('Error checking if already saved: $e');
      return null;
    }
  }

  /// Check if two filenames refer to the same base file
  /// Ignores the timestamp suffix added by generateUniqueFileName()
  /// Example: "IMG.jpg" == "IMG_1234567890123.jpg"
  bool _isSameBaseFile(String file1, String file2) {
    // Remove timestamp suffix pattern (_{10-13 digits}) for comparison
    // The timestamp can be 10-13 digits (seconds or milliseconds since epoch)
    final base1 = file1.replaceAll(RegExp(r'_\d{10,13}\.'), '.');
    final base2 = file2.replaceAll(RegExp(r'_\d{10,13}\.'), '.');

    // Also handle case where one has extension and other doesn't
    final name1 = path.basenameWithoutExtension(base1);
    final name2 = path.basenameWithoutExtension(base2);

    return name1 == name2;
  }

  /// Register saved file with MediaStore so it appears in gallery apps
  Future<void> _registerWithMediaStore(String filePath, bool isVideo) async {
    try {
      // Use photo_manager to register the file with MediaStore
      // This ensures the file appears in gallery apps immediately
      final title = path.basename(filePath);

      if (isVideo) {
        // Register video with MediaStore
        final assetEntity = await PhotoManager.editor.saveVideo(
          File(filePath),
          title: title,
        );
        if (assetEntity != null) {
          debugPrint('✅ Video registered with MediaStore');
        } else {
          debugPrint('⚠️  Failed to register video with MediaStore (file may still work)');
        }
      } else {
        // Register image with MediaStore
        final assetEntity = await PhotoManager.editor.saveImageWithPath(
          filePath,
          title: title,
        );
        if (assetEntity != null) {
          debugPrint('✅ Image registered with MediaStore');
        } else {
          debugPrint('⚠️  Failed to register image with MediaStore (file may still work)');
        }
      }
    } catch (e) {
      debugPrint('⚠️  MediaStore registration failed: $e');
      debugPrint('   File was saved but may not appear in gallery immediately');
    }
  }

  /// Get all possible WhatsApp status directories
  Future<List<Directory>> _getWhatsAppStatusDirectories() async {
    try {
      // Get the actual device storage root, not the app-specific directory
      final storageRoot = await _getStorageRoot();
      if (storageRoot == null) {
        debugPrint('Storage root is null');
        return [];
      }

      debugPrint('Storage root: $storageRoot');

      final directories = <Directory>[];

      // Check all possible status paths
      for (final statusPath in AppConstants.allStatusPaths) {
        final whatsappStatusPath = path.join(
          storageRoot,
          statusPath,
        );

        debugPrint('Checking path: $whatsappStatusPath');

        final directory = Directory(whatsappStatusPath);

        try {
          final exists = await directory.exists();
          debugPrint('  Exists: $exists');

          if (exists) {
            debugPrint('✓ Found WhatsApp directory: $whatsappStatusPath');
            directories.add(directory);
          }
        } catch (e) {
          debugPrint('  ✗ Error checking path: $e');
        }
      }

      debugPrint('Total directories found: ${directories.length}');

      // Also try to check what's in Android/media directory
      final mediaDir = Directory(path.join(storageRoot, 'Android/media'));
      if (await mediaDir.exists()) {
        debugPrint('Android/media directory exists!');
        try {
          final entities = await mediaDir.list().take(10).toList();
          for (final entity in entities) {
            debugPrint('  Found in media: ${entity.path}');
          }
        } catch (e) {
          debugPrint('  Error listing media: $e');
        }
      }

      return directories;
    } catch (e) {
      debugPrint('Error getting WhatsApp directories: $e');
      return [];
    }
  }

  /// Get the actual device storage root path
  Future<String?> _getStorageRoot() async {
    try {
      // Method 1: Use /storage/emulated/0 directly
      final testPath = '/storage/emulated/0';
      final testDir = Directory(testPath);
      if (await testDir.exists()) {
        return testPath;
      }

      // Method 2: Try parsing from external storage directory
      final externalDir = await getExternalStorageDirectory();
      if (externalDir != null) {
        // Path will be like: /storage/emulated/0/Android/data/com.package.name/files
        // We want: /storage/emulated/0
        final parts = externalDir.path.split('/');
        // Reconstruct path up to "emulated/0"
        if (parts.length >= 3) {
          return '${parts[0]}/${parts[1]}/${parts[2]}';
        }
      }

      return null;
    } catch (e) {
      debugPrint('Error getting storage root: $e');
      return null;
    }
  }

  /// Get or create save directory for saved statuses
  /// Uses direct path to public Pictures folder for better compatibility
  Future<Directory?> _getSaveDirectory() async {
    try {
      // Use direct external storage path instead of navigating from app directory
      // This is more reliable than getExternalStorageDirectory().parent
      final storageRoot = '/storage/emulated/0';

      // Navigate to Pictures folder
      final picturesDir = Directory(path.join(storageRoot, 'Pictures'));

      // Create Pictures directory if it doesn't exist (should already exist)
      if (!await picturesDir.exists()) {
        await picturesDir.create(recursive: true);
      }

      // Create StatusSaver folder
      final statusSaverDir = Directory(
        path.join(picturesDir.path, AppConstants.statusSaverFolder),
      );

      // Create StatusSaver directory if it doesn't exist
      if (!await statusSaverDir.exists()) {
        await statusSaverDir.create(recursive: true);
      }

      debugPrint('Save directory: ${statusSaverDir.path}');
      return statusSaverDir;
    } catch (e) {
      debugPrint('Error getting save directory: $e');
      return null;
    }
  }

  /// Check if WhatsApp is installed
  Future<bool> isWhatsAppInstalled() async {
    final directories = await _getWhatsAppStatusDirectories();
    return directories.isNotEmpty;
  }

  /// Delete status from WhatsApp folder
  Future<bool> deleteStatus(StatusItem status) async {
    try {
      final file = File(status.path);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error deleting status: $e');
      return false;
    }
  }

  /// Get all saved statuses from StatusSaver folder
  Future<List<StatusItem>> getSavedStatuses() async {
    try {
      final saveDir = await _getSaveDirectory();

      if (saveDir == null || !(await saveDir.exists())) {
        return [];
      }

      final files = await saveDir.list().toList();
      final savedStatuses = <StatusItem>[];

      for (final file in files) {
        if (file is File && FileUtils.isSupportedFile(file.path)) {
          try {
            final statusItem = StatusItem.fromFile(file);
            savedStatuses.add(statusItem);
          } catch (e) {
            debugPrint('Error creating saved status item: $e');
          }
        }
      }

      // Sort by creation date (newest first)
      savedStatuses.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return savedStatuses;
    } catch (e) {
      debugPrint('Error fetching saved statuses: $e');
      return [];
    }
  }

  /// Check if a status has already been saved
  /// Returns true if a matching file exists in the save directory
  Future<bool> isStatusSaved(StatusItem status) async {
    final saveDir = await _getSaveDirectory();
    if (saveDir == null) return false;

    final existingPath = await _isAlreadySaved(status, saveDir);
    return existingPath != null;
  }
}
