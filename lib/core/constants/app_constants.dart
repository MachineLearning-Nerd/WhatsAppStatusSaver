import 'package:flutter/material.dart';

/// App-wide constants for WhatsApp Status Saver
class AppConstants {
  // App Info
  static const String appName = 'WhatsApp Status Saver';
  static const String appVersion = '1.0.0';

  // WhatsApp Status Directory Paths
  // For Android 11+ (Android/media)
  static const String whatsappMediaPath = 'Android/media/com.whatsapp/WhatsApp/Media/.Statuses';
  static const String whatsappBusinessMediaPath = 'Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses';

  // For Android 10 and below (Android/data)
  static const String whatsappDataPath = 'Android/data/com.whatsapp/files/WhatsApp/.Statuses';
  static const String whatsappBusinessDataPath = 'Android/data/com.whatsapp.w4b/files/WhatsApp Business/.Statuses';

  // All possible status paths (will be checked in order)
  static const List<String> allStatusPaths = [
    whatsappMediaPath,
    whatsappBusinessMediaPath,
    whatsappDataPath,
    whatsappBusinessDataPath,
  ];

  // App Save Directory
  static const String statusSaverFolder = 'StatusSaver';

  // Supported File Extensions
  static const List<String> imageExtensions = ['.jpg', '.jpeg', '.png', '.webp'];
  static const List<String> videoExtensions = ['.mp4', '.gif', '.webm'];

  // Grid Configuration
  static const int gridCrossAxisCount = 2;
  static const double gridSpacing = 8.0;
  static const double gridAspectRatio = 1.0;
  static const double gridViewCacheExtent = 500.0;

  // Animation Durations
  static const Duration defaultAnimationDuration = Duration(milliseconds: 300);
  static const Duration fastAnimationDuration = Duration(milliseconds: 150);

  // File Size Limits
  static const int maxFileSizeInMB = 50;
  static const int maxFileSizeInBytes = maxFileSizeInMB * 1024 * 1024;

  // Cache Configuration
  static const Duration imageCacheDuration = Duration(days: 7);
  static const int maxCacheObjects = 100;
  static const int thumbnailSize = 400;

  // Video Configuration
  static const Duration videoInitTimeout = Duration(seconds: 5);
  static const int videoBufferChunks = 10;
  static const Duration bufferUpdateInterval = Duration(milliseconds: 100);
}

/// WhatsApp-like color palette
class AppColors {
  static const Color whatsappGreen = Color(0xFF075E54);
  static const Color whatsappLightGreen = Color(0xFF25D366);
  static const Color whatsappDarkGreen = Color(0xFF025144);
  static const Color whatsappBackground = Color(0xFFECE5DD);
  static const Color whatsappLightBackground = Color(0xFFF0F2F5);
  static const Color whatsappWhite = Color(0xFFFFFFFF);
  static const Color whatsappGrey = Color(0xFF8696A0);
  static const Color whatsappDarkGrey = Color(0xFF54656F);
  static const Color whatsappBlack = Color(0xFF000000);

  static const Color errorColor = Color(0xFFEA0038);
  static const Color successColor = Color(0xFF25D366);
  static const Color warningColor = Color(0xFFFFB900);

  // Semi-transparent overlays
  static const Color overlayDark = Color(0x80000000);
  static const Color overlayLight = Color(0x40FFFFFF);
}
