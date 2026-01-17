import 'dart:io';
import 'package:whatsapp_status_saver/core/utils/file_utils.dart';

/// Represents a WhatsApp status item (image or video)
class StatusItem {
  final String path;
  final StatusType type;
  final DateTime createdAt;
  final int fileSize;
  final String fileName;

  StatusItem({
    required this.path,
    required this.type,
    required this.createdAt,
    required this.fileSize,
    required this.fileName,
  });

  /// Create StatusItem from file
  factory StatusItem.fromFile(File file) {
    final stat = file.statSync();
    return StatusItem(
      path: file.path,
      type: FileUtils.isImage(file.path)
          ? StatusType.image
          : StatusType.video,
      createdAt: stat.modified,
      fileSize: stat.size,
      fileName: FileUtils.getFileName(file.path),
    );
  }

  /// Check if status is video
  bool get isVideo => type == StatusType.video;

  /// Check if status is image
  bool get isImage => type == StatusType.image;

  /// Get formatted file size
  String get formattedFileSize => FileUtils.getFormattedFileSize(fileSize);

  /// Check if file size is valid
  bool get isFileSizeValid => FileUtils.isFileSizeValid(fileSize);

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'type': type.index,
      'createdAt': createdAt.toIso8601String(),
      'fileSize': fileSize,
      'fileName': fileName,
    };
  }

  /// Create from JSON
  factory StatusItem.fromJson(Map<String, dynamic> json) {
    return StatusItem(
      path: json['path'] as String,
      type: StatusType.values[json['type'] as int],
      createdAt: DateTime.parse(json['createdAt'] as String),
      fileSize: json['fileSize'] as int,
      fileName: json['fileName'] as String,
    );
  }

  @override
  String toString() {
    return 'StatusItem(path: $path, type: $type, fileName: $fileName)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is StatusItem && other.path == path;
  }

  @override
  int get hashCode => path.hashCode;
}

/// Enum representing status type
enum StatusType { image, video }

/// Extension on StatusType for display name
extension StatusTypeExtension on StatusType {
  String get displayName {
    switch (this) {
      case StatusType.image:
        return 'Image';
      case StatusType.video:
        return 'Video';
    }
  }
}
