import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service for persisting user preferences and settings
class StorageService {
  static const String _folderKey = 'whatsapp_status_folder';

  /// Save the selected WhatsApp folder path
  /// Returns true if save was successful
  Future<bool> saveFolderPath(String path) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setString(_folderKey, path);
    } catch (e) {
      debugPrint('Error saving folder path: $e');
      return false;
    }
  }

  /// Get the saved WhatsApp folder path
  /// Returns null if no folder has been selected
  Future<String?> getFolderPath() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_folderKey);
    } catch (e) {
      debugPrint('Error getting folder path: $e');
      return null;
    }
  }

  /// Check if a folder path has been saved
  Future<bool> hasFolder() async {
    final path = await getFolderPath();
    return path != null && path.isNotEmpty;
  }

  /// Clear the saved folder path
  Future<void> clearPath() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_folderKey);
    } catch (e) {
      debugPrint('Error clearing folder path: $e');
    }
  }
}
