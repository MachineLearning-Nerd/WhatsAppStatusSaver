import 'package:path/path.dart' as path;
import 'package:whatsapp_status_saver/core/constants/app_constants.dart';

/// Utility class for file operations
class FileUtils {
  /// Check if file is an image based on extension
  static bool isImage(String filePath) {
    final extension = path.extension(filePath).toLowerCase();
    return AppConstants.imageExtensions.contains(extension);
  }

  /// Check if file is a video based on extension
  static bool isVideo(String filePath) {
    final extension = path.extension(filePath).toLowerCase();
    return AppConstants.videoExtensions.contains(extension);
  }

  /// Check if file is supported (image or video)
  static bool isSupportedFile(String filePath) {
    return isImage(filePath) || isVideo(filePath);
  }

  /// Get file size in human-readable format
  static String getFormattedFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  /// Get file name from path
  static String getFileName(String filePath) {
    return path.basename(filePath);
  }

  /// Check if file size exceeds limit
  static bool isFileSizeValid(int bytes) {
    return bytes <= AppConstants.maxFileSizeInBytes;
  }

  /// Extract file extension
  static String getFileExtension(String filePath) {
    return path.extension(filePath).toLowerCase();
  }

  /// Generate unique filename for saved status
  static String generateUniqueFileName(String originalFileName) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final extension = path.extension(originalFileName);
    final baseName = path.basenameWithoutExtension(originalFileName);
    return '${baseName}_$timestamp$extension';
  }
}
