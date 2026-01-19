import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:photo_manager/photo_manager.dart';
import 'package:media_scanner/media_scanner.dart';
import 'package:whatsapp_status_saver/core/constants/app_constants.dart';
import 'package:whatsapp_status_saver/core/utils/file_utils.dart';
import 'package:whatsapp_status_saver/data/models/status_item.dart';

/// Repository for managing WhatsApp status files
class StatusRepository {
  /// Validate file content by checking magic numbers (file signatures)
  /// This prevents files with spoofed extensions from being processed
  Future<bool> _isValidFileContent(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return false;

      // Read first 12 bytes for magic number validation
      final stream = file.openRead(0, 12);
      final bytes = await stream.first;

      if (bytes.isEmpty) return false;

      final extension = path.extension(filePath).toLowerCase();

      // Validate image magic numbers
      if (AppConstants.imageExtensions.contains(extension)) {
        return _isValidImageMagicNumber(bytes);
      }

      // Validate video magic numbers
      if (AppConstants.videoExtensions.contains(extension)) {
        return _isValidVideoMagicNumber(bytes);
      }

      return false;
    } catch (e) {
      debugPrint('Error validating file content: $e');
      return false;
    }
  }

  /// Check if bytes match valid image magic numbers
  bool _isValidImageMagicNumber(List<int> bytes) {
    if (bytes.length < 4) return false;

    // JPEG: FF D8 FF
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      debugPrint('✅ Valid JPEG magic number');
      return true;
    }

    // PNG: 89 50 4E 47 (‡PNG)
    if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
      debugPrint('✅ Valid PNG magic number');
      return true;
    }

    // WebP: RIFF....WEBP
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 && bytes[1] == 0x49 && bytes[2] == 0x46 && bytes[3] == 0x46 && // "RIFF"
        bytes[8] == 0x57 && bytes[9] == 0x45 && bytes[10] == 0x42 && bytes[11] == 0x50) { // "WEBP"
      debugPrint('✅ Valid WebP magic number');
      return true;
    }

    debugPrint('❌ Invalid image magic number');
    return false;
  }

  /// Check if bytes match valid video magic numbers
  bool _isValidVideoMagicNumber(List<int> bytes) {
    if (bytes.length < 12) return false;

    // MP4: Start with box structure (00 00 00 XX 66 74 79 70 = "ftyp")
    // or (00 00 00 XX 6D 6F 6F 76 = "moov")
    // The first 4 bytes are the box size, next 4 are the box type
    if (bytes[4] == 0x66 && bytes[5] == 0x74 && bytes[6] == 0x79 && bytes[7] == 0x70) {
      debugPrint('✅ Valid MP4 magic number (ftyp)');
      return true;
    }

    if (bytes[4] == 0x6D && bytes[5] == 0x6F && bytes[6] == 0x6F && bytes[7] == 0x76) {
      debugPrint('✅ Valid MP4 magic number (moov)');
      return true;
    }

    // WebM: EBML header (1A 45 DF A3)
    if (bytes[0] == 0x1A && bytes[1] == 0x45 && bytes[2] == 0xDF && bytes[3] == 0xA3) {
      debugPrint('✅ Valid WebM magic number');
      return true;
    }

    // GIF: GIF87a or GIF89a
    if (bytes.length >= 6 &&
        bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46 && // "GIF"
        bytes[3] == 0x38 && // "8"
        (bytes[4] == 0x37 || bytes[4] == 0x39) && // "7" or "9"
        bytes[5] == 0x61) { // "a"
      debugPrint('✅ Valid GIF magic number');
      return true;
    }

    debugPrint('❌ Invalid video magic number');
    return false;
  }
  /// Fetch all available WhatsApp statuses using MediaStore
  ///
  /// [directoryPath] - Optional path to WhatsApp status folder for filtering.
  /// Extracts the package name path (e.g., "com.whatsapp.w4b/WhatsApp Business/Media/.Statuses")
  /// and uses it to filter MediaStore results.
  Future<List<StatusItem>> fetchWhatsAppStatuses({String? directoryPath}) async {
    // Extract path filter from directoryPath if provided
    // Example: /storage/emulated/0/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses
    // Extracts: com.whatsapp.w4b/WhatsApp Business/Media/.Statuses
    String? targetPath;
    if (directoryPath != null && directoryPath.isNotEmpty) {
      targetPath = _extractWhatsAppPathFilter(directoryPath);
      if (targetPath != null) {
        debugPrint('🎯 Extracted path filter: $targetPath');
      }
    }

    // Use MediaStore API for all cases (direct file I/O doesn't work with granular permissions)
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

      final statuses = <StatusItem>[];

      // Debug counters
      var totalAssetsProcessed = 0;
      var assetsPassedFilter = 0;
      var assetsFailedFilter = 0;
      var nullFileCount = 0;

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
          final assetCount = await collection.assetCountAsync;
          debugPrint('📦 Collection: ${collection.name}');
          debugPrint('   Asset count: $assetCount');
          debugPrint('   Collection ID: ${collection.id}');

          final assets = await collection.getAssetListRange(
            start: 0,
            end: assetCount,
          );

          debugPrint('   Retrieved ${assets.length} assets');

          for (final asset in assets) {
            totalAssetsProcessed++;
            final file = await asset.file;

            // Log null files
            if (file == null) {
              nullFileCount++;
              debugPrint('⚠️  Asset returned null file');
              debugPrint('   Asset ID: ${asset.id}');
              debugPrint('   Asset type: ${asset.type}');
              continue;
            }

            debugPrint('📄 Processing asset: ${file.path}');

            if (_isInWhatsAppDirectory(file.path, targetPath)) {
              assetsPassedFilter++;
              try {
                final statusItem = StatusItem.fromFile(file);
                if (statusItem.isFileSizeValid) {
                  statuses.add(statusItem);
                  debugPrint('  ✓ Image: ${statusItem.fileName}');
                }
              } catch (e) {
                debugPrint('  ✗ Error: $e');
              }
            } else {
              assetsFailedFilter++;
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
          final assetCount = await collection.assetCountAsync;
          debugPrint('📦 Collection: ${collection.name}');
          debugPrint('   Asset count: $assetCount');
          debugPrint('   Collection ID: ${collection.id}');

          final assets = await collection.getAssetListRange(
            start: 0,
            end: assetCount,
          );

          debugPrint('   Retrieved ${assets.length} assets');

          for (final asset in assets) {
            totalAssetsProcessed++;
            final file = await asset.file;

            // Log null files
            if (file == null) {
              nullFileCount++;
              debugPrint('⚠️  Asset returned null file');
              debugPrint('   Asset ID: ${asset.id}');
              debugPrint('   Asset type: ${asset.type}');
              continue;
            }

            debugPrint('📄 Processing asset: ${file.path}');

            if (_isInWhatsAppDirectory(file.path, targetPath)) {
              assetsPassedFilter++;
              try {
                final statusItem = StatusItem.fromFile(file);
                if (statusItem.isFileSizeValid) {
                  statuses.add(statusItem);
                  debugPrint('  ✓ Video: ${statusItem.fileName}');
                }
              } catch (e) {
                debugPrint('  ✗ Error: $e');
              }
            } else {
              assetsFailedFilter++;
            }
          }
        }
      } catch (e) {
        debugPrint('❌ Error fetching videos: $e');
      }

      // Sort by creation date (newest first)
      statuses.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      // Summary logging
      debugPrint('');
      debugPrint('📊 === MEDIASTORE DEBUG SUMMARY ===');
      debugPrint('📊 Total assets processed: $totalAssetsProcessed');
      debugPrint('📊 Assets passed filter: $assetsPassedFilter');
      debugPrint('📊 Assets failed filter: $assetsFailedFilter');
      debugPrint('📊 Null files encountered: $nullFileCount');
      debugPrint('📊 Valid statuses loaded: ${statuses.length}');
      debugPrint('=================================');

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
      // Validate file content before saving (security check)
      if (!await _isValidFileContent(status.path)) {
        debugPrint('❌ File content validation failed for: ${status.path}');
        debugPrint('   File may be corrupted or have a spoofed extension');
        return null;
      }

      // Get appropriate save directory based on media type
      saveDir = await _getSaveDirectory(isVideo: status.isVideo);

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

      // For videos, also check the Movies/StatusSaver directory
      List<Directory> directoriesToCheck = [saveDir];
      if (status.isVideo) {
        final videoDir = await _getSaveDirectory(isVideo: true);
        if (videoDir != null && videoDir.path != saveDir.path) {
          directoriesToCheck.add(videoDir);
        }
      }

      for (final dir in directoriesToCheck) {
        final entities = await dir.list().toList();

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
              // CRITICAL: Verify file actually exists before returning path
              // This prevents returning stale paths from moved/deleted files
              if (await existingFile.exists()) {
                debugPrint('🔍 Found duplicate: $existingFileName (size: $sourceSize bytes)');
                debugPrint('   Path: ${existingFile.path}');
                return existingFile.path;
              } else {
                debugPrint('⚠️  Duplicate file exists in listing but not on disk: ${existingFile.path}');
              }
            } else {
              debugPrint('⚠️  Same filename but different size: $existingFileName');
            }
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
    // Try MediaScanner first (more reliable, no duplicates)
    final scanned = await _scanFileWithRetry(filePath, maxRetries: 3);

    if (scanned) {
      debugPrint('✅ File scanned with MediaScanner: $filePath');
      return;
    }

    // Fallback to PhotoManager if MediaScanner fails
    debugPrint('⚠️ MediaScanner failed, trying PhotoManager fallback');
    try {
      final title = path.basename(filePath);
      if (isVideo) {
        await PhotoManager.editor.saveVideo(File(filePath), title: title);
      } else {
        await PhotoManager.editor.saveImageWithPath(filePath, title: title);
      }
      debugPrint('✅ File registered with PhotoManager fallback');
    } catch (e) {
      debugPrint('❌ All MediaStore registration methods failed: $e');
      debugPrint('⚠️ File saved but may not appear in gallery');
    }
  }

  /// Scan file with MediaScanner and retry mechanism
  Future<bool> _scanFileWithRetry(String filePath, {int maxRetries = 3}) async {
    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        await MediaScanner.loadMedia(path: filePath);
        return true;
      } catch (e) {
        debugPrint('⚠️ MediaScanner scan failed (attempt $attempt/$maxRetries): $e');
        if (attempt < maxRetries) {
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }
    }
    return false;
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

  /// Validate that a path is safe and doesn't contain directory traversal
  bool _isPathSafe(String targetPath) {
    if (targetPath.isEmpty) return false;

    // Normalize the path to resolve any '..' or '.'
    final normalized = path.normalize(targetPath);

    // Check for path traversal attempts
    if (normalized.contains('..')) {
      debugPrint('❌ Path traversal detected: $targetPath');
      return false;
    }

    // Define allowed storage roots
    const validRoots = [
      '/storage/emulated/0',
      '/storage/self/primary',
    ];

    // Ensure path starts with a valid root
    return validRoots.any((root) => normalized.startsWith(root));
  }

  /// Extract WhatsApp path filter from full directory path
  /// Converts: /storage/emulated/0/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses
  /// To: com.whatsapp.w4b/WhatsApp Business/Media/.Statuses
  /// This is used to filter MediaStore results
  String? _extractWhatsAppPathFilter(String directoryPath) {
    try {
      // Validate path is safe before extracting
      if (!_isPathSafe(directoryPath)) {
        debugPrint('❌ Unsafe path provided for filtering: $directoryPath');
        return null;
      }

      // Extract path after "Android/media/" if present
      if (directoryPath.contains('Android/media/')) {
        final mediaIndex = directoryPath.indexOf('Android/media/');
        final filterPath = directoryPath.substring(mediaIndex + 'Android/media/'.length);
        debugPrint('✅ Extracted path filter: $filterPath');
        return filterPath;
      }

      // If no Android/media path, check if it's a valid WhatsApp path
      // and extract a reasonable filter
      if (directoryPath.contains('.Statuses')) {
        // Extract package name and status path
        final parts = directoryPath.split('/');
        final statusIndex = parts.indexWhere((part) => part.contains('.Statuses'));

        if (statusIndex > 0) {
          // Look for package name (com.whatsapp.*)
          final packageIndex = parts.indexWhere((part) => part.startsWith('com.whatsapp'));

          if (packageIndex > 0 && packageIndex < statusIndex) {
            final filterPath = parts.sublist(packageIndex, statusIndex + 1).join('/');
            debugPrint('✅ Extracted path filter: $filterPath');
            return filterPath;
          }
        }
      }

      debugPrint('⚠️  Could not extract path filter from: $directoryPath');
      return null;
    } catch (e) {
      debugPrint('❌ Error extracting path filter: $e');
      return null;
    }
  }

  /// Check if a file path is within the WhatsApp status directory
  /// Uses the extracted filter to match files from MediaStore
  ///
  /// [filePath] - Full path to check (e.g., from MediaStore)
  /// [targetPath] - Optional filter path (e.g., "com.whatsapp.w4b/WhatsApp Business/Media/.Statuses")
  /// If null, accepts any .Statuses path
  bool _isInWhatsAppDirectory(String filePath, String? targetPath) {
    // Log every path being checked
    debugPrint('🔍 Checking path: $filePath');
    debugPrint('   Target: $targetPath');

    // If no target path, accept any WhatsApp status
    if (targetPath == null) {
      final result = filePath.contains('.Statuses');
      debugPrint('   Result (no target): $result');
      return result;
    }

    // Check if the file path contains the target filter
    // This matches files from the specific WhatsApp package
    final isInPath = filePath.contains(targetPath);

    // Also verify it's a status file
    final isStatusFile = filePath.contains('.Statuses');
    final result = isInPath && isStatusFile;

    debugPrint('   isInPath: $isInPath');
    debugPrint('   isStatusFile: $isStatusFile');
    debugPrint('   Final result: $result');

    return result;
  }

  /// Get the actual device storage root path
  Future<String?> _getStorageRoot() async {
    try {
      // Use proper Android APIs instead of hardcoded paths
      final externalDir = await getExternalStorageDirectory();
      if (externalDir != null) {
        debugPrint('🔍 External storage directory: ${externalDir.path}');
        // Path will be like: /storage/emulated/0/Android/data/com.package.name/files
        // We want: /storage/emulated/0
        final parts = externalDir.path.split('/');
        debugPrint('🔍 Path parts: ${parts.take(6).join('/')}');

        // Reconstruct path up to "emulated/0" (parts: '', 'storage', 'emulated', '0', ...)
        if (parts.length >= 4) {
          final storageRoot = '/${parts[1]}/${parts[2]}/${parts[3]}';
          debugPrint('🔍 Constructed storage root: $storageRoot');

          // Validate the constructed path
          if (_isPathSafe(storageRoot)) {
            return storageRoot;
          } else {
            debugPrint('❌ Unsafe storage root detected: $storageRoot');
            return null;
          }
        }
      }

      // Fallback: Try common storage paths with validation
      debugPrint('🔍 Trying fallback paths...');
      const fallbackPaths = ['/storage/emulated/0', '/storage/self/primary'];
      for (final testPath in fallbackPaths) {
        debugPrint('🔍 Testing fallback: $testPath');
        if (_isPathSafe(testPath)) {
          final testDir = Directory(testPath);
          if (await testDir.exists()) {
            debugPrint('✅ Using fallback: $testPath');
            return testPath;
          }
        }
      }

      return null;
    } catch (e) {
      debugPrint('Error getting storage root: $e');
      return null;
    }
  }

  /// Get or create save directory for saved statuses
  /// Uses validated storage root for security
  /// [isVideo] - If true, saves to Movies folder, otherwise Pictures folder
  Future<Directory?> _getSaveDirectory({bool isVideo = false}) async {
    try {
      // Use validated storage root instead of hardcoded path
      final storageRoot = await _getStorageRoot();
      if (storageRoot == null) {
        debugPrint('❌ Could not determine safe storage root');
        return null;
      }

      if (isVideo) {
        // Videos go to Movies folder (Android's standard for videos)
        final moviesPath = path.join(storageRoot, 'Movies');
        final moviesDir = Directory(moviesPath);

        if (!_isPathSafe(moviesPath)) {
          debugPrint('❌ Unsafe Movies directory path: $moviesPath');
          return null;
        }

        if (!await moviesDir.exists()) {
          await moviesDir.create(recursive: true);
        }

        // Create StatusSaver folder inside Movies
        final statusSaverPath = path.join(moviesDir.path, AppConstants.statusSaverFolder);

        if (!_isPathSafe(statusSaverPath)) {
          debugPrint('❌ Unsafe StatusSaver directory path: $statusSaverPath');
          return null;
        }

        final statusSaverDir = Directory(statusSaverPath);
        if (!await statusSaverDir.exists()) {
          await statusSaverDir.create(recursive: true);
        }

        debugPrint('Save directory (video): ${statusSaverDir.path}');
        return statusSaverDir;
      } else {
        // Images go to Pictures folder (Android's standard for images)
        final picturesPath = path.join(storageRoot, 'Pictures');
        final picturesDir = Directory(picturesPath);

        if (!_isPathSafe(picturesPath)) {
          debugPrint('❌ Unsafe Pictures directory path: $picturesPath');
          return null;
        }

        if (!await picturesDir.exists()) {
          await picturesDir.create(recursive: true);
        }

        // Create StatusSaver folder inside Pictures
        final statusSaverPath = path.join(picturesDir.path, AppConstants.statusSaverFolder);

        if (!_isPathSafe(statusSaverPath)) {
          debugPrint('❌ Unsafe StatusSaver directory path: $statusSaverPath');
          return null;
        }

        final statusSaverDir = Directory(statusSaverPath);
        if (!await statusSaverDir.exists()) {
          await statusSaverDir.create(recursive: true);
        }

        debugPrint('Save directory (image): ${statusSaverDir.path}');
        return statusSaverDir;
      }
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

  /// Get all saved statuses from StatusSaver folders
  /// Checks both Pictures/StatusSaver (images) and Movies/StatusSaver (videos)
  Future<List<StatusItem>> getSavedStatuses() async {
    try {
      final imageDir = await _getSaveDirectory(isVideo: false);
      final videoDir = await _getSaveDirectory(isVideo: true);

      final savedStatuses = <StatusItem>[];

      // Fetch images from Pictures/StatusSaver
      if (imageDir != null && await imageDir.exists()) {
        final files = await imageDir.list().toList();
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
      }

      // Fetch videos from Movies/StatusSaver
      if (videoDir != null && await videoDir.exists()) {
        final files = await videoDir.list().toList();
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
    // Check the appropriate directory based on media type
    final saveDir = await _getSaveDirectory(isVideo: status.isVideo);
    if (saveDir == null) return false;

    final existingPath = await _isAlreadySaved(status, saveDir);
    return existingPath != null;
  }
}
