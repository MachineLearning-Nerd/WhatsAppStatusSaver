import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';

/// Service for handling app permissions
/// Uses granular media permissions for Android 13+ (API 33+)
class PermissionService {
  /// Check if platform is Android
  static bool get isAndroid => Platform.isAndroid;

  /// Check if Android 13 or above (API 33+)
  /// For Android 13+, we use granular media permissions
  static bool get isAndroid13OrAbove {
    if (!isAndroid) return false;
    // Note: In production, use device_info_plus package to get actual API level
    // For now, we assume we're targeting Android 13+
    return true;
  }

  /// Request required media permissions
  /// On Android 13+: Requests READ_MEDIA_IMAGES and READ_MEDIA_VIDEO
  /// On Android 12-: Requests READ_EXTERNAL_STORAGE
  Future<PermissionStatus> requestStoragePermission() async {
    if (!isAndroid) {
      return PermissionStatus.granted;
    }

    try {
      if (isAndroid13OrAbove) {
        // Android 13+ (API 33+) uses granular media permissions
        // These are auto-granted to users upgrading from Android 12
        final imageStatus = await Permission.photos.request();
        final videoStatus = await Permission.videos.request();

        debugPrint('Photos permission: $imageStatus');
        debugPrint('Videos permission: $videoStatus');

        // Grant if at least one is granted (user can view images OR videos)
        if (imageStatus.isGranted || videoStatus.isGranted) {
          return PermissionStatus.granted;
        }

        // Check if both are permanently denied
        if (imageStatus.isPermanentlyDenied && videoStatus.isPermanentlyDenied) {
          return PermissionStatus.permanentlyDenied;
        }

        // Check if at least one is permanently denied
        if (imageStatus.isPermanentlyDenied || videoStatus.isPermanentlyDenied) {
          return PermissionStatus.permanentlyDenied;
        }

        return PermissionStatus.denied;
      } else {
        // Android 12 and below uses READ_EXTERNAL_STORAGE
        final status = await Permission.storage.request();
        debugPrint('Storage permission: $status');
        return status;
      }
    } catch (e) {
      debugPrint('Error requesting permissions: $e');
      return PermissionStatus.denied;
    }
  }

  /// Check if media permissions are granted
  /// Returns true if we have access to at least images or videos
  Future<bool> arePermissionsGranted() async {
    if (!isAndroid) return true;

    try {
      if (isAndroid13OrAbove) {
        // On Android 13+, check if we have at least photos or videos permission
        final imageStatus = await Permission.photos.status;
        final videoStatus = await Permission.videos.status;
        final hasPermission = imageStatus.isGranted || videoStatus.isGranted;
        debugPrint('Has media permission: $hasPermission');
        return hasPermission;
      } else {
        // On Android 12-, check storage permission
        final status = await Permission.storage.status;
        final hasPermission = status.isGranted;
        debugPrint('Has storage permission: $hasPermission');
        return hasPermission;
      }
    } catch (e) {
      debugPrint('Error checking permissions: $e');
      return false;
    }
  }

  /// Open app settings page
  Future<bool> openSettings() async {
    try {
      return await openAppSettings();
    } catch (e) {
      debugPrint('Error opening app settings: $e');
      return false;
    }
  }

  /// Check if permission is permanently denied
  Future<bool> isPermanentlyDenied() async {
    if (!isAndroid) return false;

    try {
      if (isAndroid13OrAbove) {
        final imageStatus = await Permission.photos.status;
        final videoStatus = await Permission.videos.status;
        // Only permanently denied if BOTH are permanently denied
        // (user can still use the app if they grant access to one type)
        return imageStatus.isPermanentlyDenied && videoStatus.isPermanentlyDenied;
      } else {
        final status = await Permission.storage.status;
        return status.isPermanentlyDenied;
      }
    } catch (e) {
      debugPrint('Error checking permanent denial: $e');
      return false;
    }
  }

  /// Get detailed permission status for UI display
  Future<Map<String, bool>> getPermissionStatus() async {
    if (!isAndroid) {
      return {'images': true, 'videos': true};
    }

    try {
      if (isAndroid13OrAbove) {
        final imageStatus = await Permission.photos.status;
        final videoStatus = await Permission.videos.status;
        return {
          'images': imageStatus.isGranted,
          'videos': videoStatus.isGranted,
        };
      } else {
        final status = await Permission.storage.status;
        return {
          'images': status.isGranted,
          'videos': status.isGranted,
        };
      }
    } catch (e) {
      debugPrint('Error getting permission status: $e');
      return {'images': false, 'videos': false};
    }
  }

  /// Check if app has MANAGE_EXTERNAL_STORAGE permission
  /// This permission is required to access Android/media/ folder on Android 11+
  Future<bool> hasManageExternalStoragePermission() async {
    if (!isAndroid) return true;

    try {
      final status = await Permission.manageExternalStorage.status;
      final hasPermission = status.isGranted;
      debugPrint('Has MANAGE_EXTERNAL_STORAGE permission: $hasPermission');
      return hasPermission;
    } catch (e) {
      debugPrint('Error checking MANAGE_EXTERNAL_STORAGE permission: $e');
      return false;
    }
  }

  /// Request MANAGE_EXTERNAL_STORAGE permission
  /// This permission is required to access Android/media/ folder on Android 11+
  /// Returns true if permission is granted
  Future<bool> requestManageExternalStoragePermission() async {
    if (!isAndroid) return true;

    try {
      debugPrint('Requesting MANAGE_EXTERNAL_STORAGE permission...');
      final status = await Permission.manageExternalStorage.request();
      final granted = status.isGranted;
      debugPrint('MANAGE_EXTERNAL_STORAGE permission result: $status');

      if (status.isPermanentlyDenied) {
        debugPrint('⚠️  MANAGE_EXTERNAL_STORAGE permanently denied. User needs to enable in app settings.');
      }

      return granted;
    } catch (e) {
      debugPrint('Error requesting MANAGE_EXTERNAL_STORAGE permission: $e');
      return false;
    }
  }

  /// Check if MANAGE_EXTERNAL_STORAGE permission is permanently denied
  Future<bool> isManageStoragePermanentlyDenied() async {
    if (!isAndroid) return false;

    try {
      final status = await Permission.manageExternalStorage.status;
      return status.isPermanentlyDenied;
    } catch (e) {
      debugPrint('Error checking permanent denial: $e');
      return false;
    }
  }
}
