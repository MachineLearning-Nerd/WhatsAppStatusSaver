import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

/// Service for generating and caching video thumbnails with hybrid memory + disk caching
///
/// Features:
/// - Memory cache for instant access to recent thumbnails
/// - Disk cache for persistence across app restarts
/// - Request deduplication to prevent duplicate generation
/// - Automatic cache management
class VideoThumbnailService {
  // Singleton pattern
  VideoThumbnailService._internal();
  static final VideoThumbnailService _instance = VideoThumbnailService._internal();
  static VideoThumbnailService get instance => _instance;

  // Memory cache: Map<videoPath, thumbnailBytes>
  final Map<String, Uint8List> _memoryCache = {};

  // Pending requests for deduplication: Map<videoPath, Completer<Uint8List?>>
  final Map<String, _ThumbnailRequest> _pendingRequests = {};

  // Disk cache directory
  Directory? _cacheDir;

  // Cache size limits
  static const int _maxMemoryCacheSize = 50; // Number of thumbnails
  static const int _maxDiskCacheSizeMB = 100; // 100MB

  /// Initialize the service and set up disk cache directory
  Future<void> _initialize() async {
    if (_cacheDir != null) return;

    try {
      final tempDir = await getTemporaryDirectory();
      _cacheDir = Directory(path.join(tempDir.path, 'video_thumbnails'));

      if (!await _cacheDir!.exists()) {
        await _cacheDir!.create(recursive: true);
      }

      // Clean up old cache if needed
      await _cleanupDiskCacheIfNeeded();
    } catch (e) {
      debugPrint('Error initializing video thumbnail cache: $e');
    }
  }

  /// Get thumbnail for a video path
  ///
  /// Returns thumbnail bytes if successful, null otherwise
  /// Checks memory cache first, then disk cache, then generates new
  Future<Uint8List?> getThumbnail(String videoPath) async {
    // Check memory cache first
    if (_memoryCache.containsKey(videoPath)) {
      return _memoryCache[videoPath];
    }

    // Check if there's already a pending request for this video
    if (_pendingRequests.containsKey(videoPath)) {
      return await _pendingRequests[videoPath]!.future;
    }

    // Create a new request
    final completer = _ThumbnailRequest();
    _pendingRequests[videoPath] = completer;

    try {
      await _initialize();

      // Check disk cache
      final diskThumbnail = await _getFromDiskCache(videoPath);
      if (diskThumbnail != null) {
        _memoryCache[videoPath] = diskThumbnail;
        _manageMemoryCache();
        completer.complete(diskThumbnail);
        return diskThumbnail;
      }

      // Generate new thumbnail
      final thumbnail = await _generateThumbnail(videoPath);
      if (thumbnail != null) {
        _memoryCache[videoPath] = thumbnail;
        await _saveToDiskCache(videoPath, thumbnail);
        _manageMemoryCache();
      }

      completer.complete(thumbnail);
      return thumbnail;
    } finally {
      _pendingRequests.remove(videoPath);
    }
  }

  /// Generate thumbnail from video file
  Future<Uint8List?> _generateThumbnail(String videoPath) async {
    try {
      // Check if video file exists
      final videoFile = File(videoPath);
      if (!await videoFile.exists()) {
        debugPrint('Video file not found: $videoPath');
        return null;
      }

      // Generate thumbnail with optimal settings
      final uint8list = await VideoThumbnail.thumbnailData(
        video: videoPath,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 512, // Limit size for performance
        maxHeight: 512,
        quality: 80, // Good quality/compression balance
        timeMs: 1000, // Skip 1 second to avoid intro black frames
      );

      if (uint8list == null || uint8list.isEmpty) {
        debugPrint('Failed to generate thumbnail for: $videoPath');
        return null;
      }

      return uint8list;
    } catch (e) {
      debugPrint('Error generating thumbnail: $e');
      return null;
    }
  }

  /// Get thumbnail from disk cache
  Future<Uint8List?> _getFromDiskCache(String videoPath) async {
    if (_cacheDir == null) return null;

    try {
      final cacheKey = _getCacheKey(videoPath);
      final cacheFile = File(path.join(_cacheDir!.path, cacheKey));

      if (await cacheFile.exists()) {
        return await cacheFile.readAsBytes();
      }
    } catch (e) {
      debugPrint('Error reading from disk cache: $e');
    }

    return null;
  }

  /// Save thumbnail to disk cache
  Future<void> _saveToDiskCache(String videoPath, Uint8List thumbnail) async {
    if (_cacheDir == null) return;

    try {
      final cacheKey = _getCacheKey(videoPath);
      final cacheFile = File(path.join(_cacheDir!.path, cacheKey));
      await cacheFile.writeAsBytes(thumbnail);
    } catch (e) {
      debugPrint('Error writing to disk cache: $e');
    }
  }

  /// Generate cache key from video path
  String _getCacheKey(String videoPath) {
    // Use file path hash as cache key
    return '${videoPath.hashCode}.jpg';
  }

  /// Manage memory cache size - remove oldest entries if needed
  void _manageMemoryCache() {
    if (_memoryCache.length <= _maxMemoryCacheSize) return;

    // Remove oldest entries (FIFO)
    final keysToRemove = _memoryCache.keys.take(
      _memoryCache.length - _maxMemoryCacheSize,
    ).toList();

    for (final key in keysToRemove) {
      _memoryCache.remove(key);
    }
  }

  /// Clean up disk cache if size exceeds limit
  Future<void> _cleanupDiskCacheIfNeeded() async {
    if (_cacheDir == null) return;

    try {
      final files = await _cacheDir!.list().toList();
      if (files.isEmpty) return;

      int totalSize = 0;
      for (final file in files) {
        if (file is File) {
          totalSize += await file.length();
        }
      }

      final maxSizeBytes = _maxDiskCacheSizeMB * 1024 * 1024;
      if (totalSize > maxSizeBytes) {
        // Sort files by last accessed time
        final fileList = files.whereType<File>().toList();
        fileList.sort((a, b) => a
            .lastAccessedSync()
            .compareTo(b.lastAccessedSync()));

        // Delete oldest files until under limit
        int currentSize = totalSize;
        for (final file in fileList) {
          if (currentSize <= maxSizeBytes * 0.8) break; // 80% threshold
          currentSize -= await file.length();
          await file.delete();
        }
      }
    } catch (e) {
      debugPrint('Error cleaning up disk cache: $e');
    }
  }

  /// Preload thumbnails for multiple videos (background task)
  ///
  /// This is useful for preloading thumbnails when the app starts
  /// or when loading a new batch of statuses
  Future<void> preloadThumbnails(List<String> videoPaths) async {
    for (final videoPath in videoPaths) {
      // Don't wait for each thumbnail, just queue them
      getThumbnail(videoPath);
    }
  }

  /// Clear all caches (memory and disk)
  Future<void> clearCache() async {
    // Clear memory cache
    _memoryCache.clear();

    // Clear disk cache
    if (_cacheDir != null && await _cacheDir!.exists()) {
      try {
        await _cacheDir!.delete(recursive: true);
        await _cacheDir!.create(recursive: true);
      } catch (e) {
        debugPrint('Error clearing disk cache: $e');
      }
    }

    debugPrint('Video thumbnail cache cleared');
  }

  /// Get memory cache size for debugging
  int get memoryCacheSize => _memoryCache.length;

  /// Get disk cache size in bytes
  Future<int> getDiskCacheSize() async {
    if (_cacheDir == null || !await _cacheDir!.exists()) return 0;

    int totalSize = 0;
    try {
      final files = await _cacheDir!.list().toList();
      for (final file in files) {
        if (file is File) {
          totalSize += await file.length();
        }
      }
    } catch (e) {
      debugPrint('Error calculating disk cache size: $e');
    }

    return totalSize;
  }
}

/// Helper class for pending thumbnail requests
class _ThumbnailRequest {
  final completer = Completer<Uint8List?>();

  Future<Uint8List?> get future => completer.future;

  void complete(Uint8List? result) {
    if (!completer.isCompleted) {
      completer.complete(result);
    }
  }
}
