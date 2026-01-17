import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:whatsapp_status_saver/core/constants/app_constants.dart';
import 'package:whatsapp_status_saver/data/services/video_thumbnail_service.dart';

/// Widget for displaying video thumbnails with loading and error states
///
/// This widget handles:
/// - Loading state while thumbnail is being generated
/// - Success state displaying the thumbnail
/// - Error state with fallback UI
/// - Automatic disposal of thumbnail data
class VideoThumbnailWidget extends StatefulWidget {
  /// Path to the video file
  final String videoPath;

  /// How the thumbnail should fit within its bounds
  final BoxFit fit;

  /// Widget to show while loading (optional)
  final Widget? placeholder;

  /// Widget to show on error (optional)
  final Widget? errorWidget;

  const VideoThumbnailWidget({
    super.key,
    required this.videoPath,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
  });

  @override
  State<VideoThumbnailWidget> createState() => _VideoThumbnailWidgetState();
}

class _VideoThumbnailWidgetState extends State<VideoThumbnailWidget> {
  /// Thumbnail data bytes
  Uint8List? _thumbnail;

  /// Loading state
  bool _isLoading = true;

  /// Error state
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  /// Load thumbnail from service
  Future<void> _loadThumbnail() async {
    try {
      final thumbnail = await VideoThumbnailService.instance.getThumbnail(
        widget.videoPath,
      );

      if (mounted) {
        setState(() {
          _thumbnail = thumbnail;
          _isLoading = false;
          _hasError = thumbnail == null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  @override
  void didUpdateWidget(VideoThumbnailWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reload if video path changed
    if (oldWidget.videoPath != widget.videoPath) {
      setState(() {
        _isLoading = true;
        _hasError = false;
        _thumbnail = null;
      });
      _loadThumbnail();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return widget.placeholder ?? _buildDefaultPlaceholder();
    }

    if (_hasError || _thumbnail == null) {
      return widget.errorWidget ?? _buildDefaultErrorWidget();
    }

    return Image.memory(
      _thumbnail!,
      fit: widget.fit,
      gaplessPlayback: true, // Prevent flicker during rebuilds
      errorBuilder: (context, error, stackTrace) {
        return widget.errorWidget ?? _buildDefaultErrorWidget();
      },
    );
  }

  /// Default loading placeholder
  Widget _buildDefaultPlaceholder() {
    return Container(
      color: AppColors.whatsappDarkGrey,
      child: const Center(
        child: CircularProgressIndicator(
          color: AppColors.whatsappWhite,
          strokeWidth: 2,
        ),
      ),
    );
  }

  /// Default error widget
  Widget _buildDefaultErrorWidget() {
    return Container(
      color: AppColors.whatsappDarkGrey,
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.videocam,
              color: AppColors.whatsappGrey,
              size: 32,
            ),
            SizedBox(height: 8),
            Text(
              'No preview',
              style: TextStyle(
                color: AppColors.whatsappGrey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
