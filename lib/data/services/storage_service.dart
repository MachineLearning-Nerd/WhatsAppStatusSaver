import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Result wrapper for storage operations
/// Provides success/failure status with optional error messages
class StorageResult {
  final bool success;
  final String? errorMessage;

  const StorageResult.success() : success = true, errorMessage = null;

  const StorageResult.failure(this.errorMessage) : success = false;

  @override
  String toString() {
    if (success) {
      return 'StorageResult(success)';
    } else {
      return 'StorageResult.failure: $errorMessage';
    }
  }
}

/// Service for persisting user preferences and settings
class StorageService {
  static const String _folderKey = 'whatsapp_status_folder';

  /// Save the selected WhatsApp folder path
  /// Returns StorageResult with success status
  Future<StorageResult> saveFolderPath(String path) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setString(_folderKey, path);

      if (saved) {
        debugPrint('✅ Folder path saved: $path');
        return const StorageResult.success();
      } else {
        debugPrint('❌ Failed to save folder path');
        return const StorageResult.failure('Could not save preference to storage');
      }
    } catch (e) {
      debugPrint('❌ Error saving folder path: $e');
      return StorageResult.failure('Failed to save: ${e.toString()}');
    }
  }

  /// Get the saved WhatsApp folder path
  /// Returns null if no folder has been selected
  Future<String?> getFolderPath() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final path = prefs.getString(_folderKey);

      if (path != null && path.isNotEmpty) {
        debugPrint('✅ Retrieved saved folder path');
      }

      return path;
    } catch (e) {
      debugPrint('❌ Error getting folder path: $e');
      return null;
    }
  }

  /// Check if a folder path has been saved
  Future<bool> hasFolder() async {
    final path = await getFolderPath();
    return path != null && path.isNotEmpty;
  }

  /// Clear the saved folder path
  /// Returns StorageResult with success status
  Future<StorageResult> clearPath() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_folderKey);
      debugPrint('✅ Folder path cleared');
      return const StorageResult.success();
    } catch (e) {
      debugPrint('❌ Error clearing folder path: $e');
      return StorageResult.failure('Failed to clear: ${e.toString()}');
    }
  }
}
