import 'package:flutter/foundation.dart';

/// Error types for categorization and user messaging
enum ErrorType {
  permission,
  network,
  storage,
  fileNotFound,
  invalidFile,
  unknown,
}

/// User-friendly error representation
/// Provides technical details for developers while showing clear messages to users
class AppError {
  final String userFriendlyMessage;
  final ErrorType type;
  final String? technicalDetails;
  final String? recoveryAction;
  final String? debugInfo;

  const AppError({
    required this.userFriendlyMessage,
    required this.type,
    this.technicalDetails,
    this.recoveryAction,
    this.debugInfo,
  });

  /// Factory to create AppError from exceptions
  factory AppError.fromException(dynamic exception, [StackTrace? stackTrace]) {
    final exceptionString = exception.toString();

    // Permission errors
    if (exceptionString.contains('Permission') ||
        exceptionString.contains('permission') ||
        exceptionString.contains('PermissionDenied')) {
      return AppError(
        userFriendlyMessage: 'Permission needed to access WhatsApp statuses',
        type: ErrorType.permission,
        technicalDetails: exceptionString,
        recoveryAction: 'Grant media access permission in Settings',
        debugInfo: stackTrace?.toString(),
      );
    }

    // File not found errors
    if (exceptionString.contains('No such file') ||
        exceptionString.contains('FileSystemException') ||
        exceptionString.contains('Path not found')) {
      return AppError(
        userFriendlyMessage: 'Status file no longer available',
        type: ErrorType.fileNotFound,
        technicalDetails: exceptionString,
        recoveryAction: 'Refresh the status list',
        debugInfo: stackTrace?.toString(),
      );
    }

    // Storage errors
    if (exceptionString.contains('Storage') ||
        exceptionString.contains('disk') ||
        exceptionString.contains('space')) {
      return AppError(
        userFriendlyMessage: 'Storage error occurred',
        type: ErrorType.storage,
        technicalDetails: exceptionString,
        recoveryAction: 'Check device storage space and try again',
        debugInfo: stackTrace?.toString(),
      );
    }

    // Network errors
    if (exceptionString.contains('Network') ||
        exceptionString.contains('Socket') ||
        exceptionString.contains('Connection')) {
      return AppError(
        userFriendlyMessage: 'Network connection issue',
        type: ErrorType.network,
        technicalDetails: exceptionString,
        recoveryAction: 'Check internet connection and try again',
        debugInfo: stackTrace?.toString(),
      );
    }

    // Invalid file errors
    if (exceptionString.contains('Invalid') ||
        exceptionString.contains('corrupted') ||
        exceptionString.contains('format')) {
      return AppError(
        userFriendlyMessage: 'File format not supported or corrupted',
        type: ErrorType.invalidFile,
        technicalDetails: exceptionString,
        recoveryAction: 'Try selecting a different status',
        debugInfo: stackTrace?.toString(),
      );
    }

    // Unknown errors - provide a safe default message
    return AppError(
      userFriendlyMessage: 'An unexpected error occurred',
      type: ErrorType.unknown,
      technicalDetails: exceptionString,
      recoveryAction: 'Please try again. If the problem persists, contact support',
      debugInfo: stackTrace?.toString(),
    );
  }

  /// Create error for specific scenarios
  factory AppError.permissionDenied() {
    return const AppError(
      userFriendlyMessage: 'Permission denied. Please grant media access.',
      type: ErrorType.permission,
      technicalDetails: 'Permission denied by user or system',
      recoveryAction: 'Open app settings and grant media permissions',
    );
  }

  factory AppError.fileNotFound(String filePath) {
    return AppError(
      userFriendlyMessage: 'Status file no longer available',
      type: ErrorType.fileNotFound,
      technicalDetails: 'File not found: $filePath',
      recoveryAction: 'Refresh the status list to see available statuses',
    );
  }

  factory AppError.invalidFileContent(String filePath) {
    return AppError(
      userFriendlyMessage: 'File format not supported or corrupted',
      type: ErrorType.invalidFile,
      technicalDetails: 'Invalid file content: $filePath',
      recoveryAction: 'This file may not be a valid image or video',
    );
  }

  factory AppError.storageError(String details) {
    return AppError(
      userFriendlyMessage: 'Could not save file. Storage may be full.',
      type: ErrorType.storage,
      technicalDetails: details,
      recoveryAction: 'Free up device storage and try again',
    );
  }

  /// Log error for debugging
  void logError() {
    debugPrint('❌ Error: $userFriendlyMessage');
    debugPrint('   Type: $type');
    if (technicalDetails != null) {
      debugPrint('   Technical: $technicalDetails');
    }
    if (recoveryAction != null) {
      debugPrint('   Recovery: $recoveryAction');
    }
    if (debugInfo != null) {
      debugPrint('   Stack: $debugInfo');
    }
  }

  /// Get full error message with recovery action
  String get fullMessage {
    if (recoveryAction != null) {
      return '$userFriendlyMessage\n\n💡 $recoveryAction';
    }
    return userFriendlyMessage;
  }

  @override
  String toString() {
    return 'AppError(type: $type, message: $userFriendlyMessage)';
  }
}

/// Extension to easily convert exceptions to AppError
extension ExceptionToAppError on Object {
  AppError toAppError([StackTrace? stackTrace]) {
    if (this is AppError) return this as AppError;
    return AppError.fromException(this, stackTrace);
  }
}
