import 'dart:io';
import 'package:flutter/material.dart';
import 'package:whatsapp_status_saver/core/constants/app_constants.dart';
import 'package:whatsapp_status_saver/data/models/status_item.dart';
import 'package:whatsapp_status_saver/presentation/home/widgets/video_thumbnail_widget.dart';

/// Widget for displaying a single status item in grid
class StatusGridItem extends StatelessWidget {
  final StatusItem status;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const StatusGridItem({
    super.key,
    required this.status,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Status thumbnail
            _buildThumbnail(),

            // Type indicator overlay
            if (status.isVideo)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.overlayDark,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow,
                    color: AppColors.whatsappWhite,
                    size: 16,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    if (status.isImage) {
      return Image.file(
        File(status.path),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildErrorWidget();
        },
      );
    } else {
      return _buildVideoThumbnail();
    }
  }

  Widget _buildVideoThumbnail() {
    return VideoThumbnailWidget(
      videoPath: status.path,
      fit: BoxFit.cover,
      placeholder: _buildVideoPlaceholder(),
      errorWidget: _buildVideoErrorWidget(),
    );
  }

  Widget _buildVideoPlaceholder() {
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

  Widget _buildVideoErrorWidget() {
    return Container(
      color: AppColors.whatsappDarkGrey,
      child: const Center(
        child: Icon(
          Icons.videocam,
          color: AppColors.whatsappGrey,
          size: 32,
        ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      color: AppColors.whatsappGrey,
      child: const Center(
        child: Icon(
          Icons.error_outline,
          color: AppColors.whatsappWhite,
        ),
      ),
    );
  }
}
