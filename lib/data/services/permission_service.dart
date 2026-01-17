import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';

/// Service for handling app permissions
class PermissionService {
  /// Check if platform is Android
  static bool get isAndroid => Platform.isAndroid;

  /// Check if Android 12 or above (API 31+)
  static bool get isAndroid12OrAbove {
    if (!isAndroid) return false;
    // Note: In real implementation, you'd use device_info_plus
    // For now, we'll assume we're targeting Android 12+
    return true;
  }

  /// Request MANAGE_EXTERNAL_STORAGE permission for accessing Android/media
  Future<PermissionStatus> requestManageStoragePermission() async {
    if (!isAndroid) {
      return PermissionStatus.granted;
    }

    try {
      final status = await Permission.manageExternalStorage.request();
      debugPrint('MANAGE_EXTERNAL_STORAGE status: $status');
      return status;
    } catch (e) {
      debugPrint('Error requesting manage storage permission: $e');
      return PermissionStatus.denied;
    }
  }

  /// Check if MANAGE_EXTERNAL_STORAGE is granted
  Future<bool> hasManageStoragePermission() async {
    if (!isAndroid) return true;

    try {
      final status = await Permission.manageExternalStorage.status;
      return status.isGranted;
    } catch (e) {
      debugPrint('Error checking manage storage permission: $e');
      return false;
    }
  }

  /// Request required permissions for Android 12+
  Future<PermissionStatus> requestStoragePermission() async {
    if (!isAndroid) {
      return PermissionStatus.granted;
    }

    try {
      // Android 12+ (API 31+) uses READ_MEDIA_IMAGES and READ_MEDIA_VIDEO
      if (isAndroid12OrAbove) {
        final imageStatus = await Permission.photos.request();
        final videoStatus = await Permission.videos.request();

        // Grant if both are granted or if at least one is granted
        if (imageStatus.isGranted || videoStatus.isGranted) {
          return PermissionStatus.granted;
        }

        // Check if permanently denied
        if (imageStatus.isPermanentlyDenied || videoStatus.isPermanentlyDenied) {
          return PermissionStatus.permanentlyDenied;
        }

        return PermissionStatus.denied;
      } else {
        // Android 11 and below uses READ_EXTERNAL_STORAGE
        final status = await Permission.storage.request();
        return status;
      }
    } catch (e) {
      debugPrint('Error requesting permissions: $e');
      return PermissionStatus.denied;
    }
  }

  /// Check if permissions are granted
  Future<bool> arePermissionsGranted() async {
    if (!isAndroid) return true;

    try {
      if (isAndroid12OrAbove) {
        final imageStatus = await Permission.photos.status;
        final videoStatus = await Permission.videos.status;
        return imageStatus.isGranted || videoStatus.isGranted;
      } else {
        final status = await Permission.storage.status;
        return status.isGranted;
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
      if (isAndroid12OrAbove) {
        final imageStatus = await Permission.photos.status;
        final videoStatus = await Permission.videos.status;
        return imageStatus.isPermanentlyDenied || videoStatus.isPermanentlyDenied;
      } else {
        final status = await Permission.storage.status;
        return status.isPermanentlyDenied;
      }
    } catch (e) {
      debugPrint('Error checking permanent denial: $e');
      return false;
    }
  }
}
