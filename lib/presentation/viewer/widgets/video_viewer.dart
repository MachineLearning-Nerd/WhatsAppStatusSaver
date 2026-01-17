import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:whatsapp_status_saver/presentation/viewer/viewer_controller.dart';

/// Widget for displaying video status with controls
class VideoViewer extends StatelessWidget {
  const VideoViewer({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ViewerController>(
      builder: (context, controller, child) {
        if (!controller.isInitialized || controller.videoController == null) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final videoController = controller.videoController!;

        return Stack(
          fit: StackFit.expand,
          children: [
            // Video player - use AspectRatio with fallback for proper scaling
            // This handles cases where videoController.value.size returns (0, 0)
            Center(
              child: AspectRatio(
                aspectRatio: videoController.value.aspectRatio == 0
                    ? 16 / 9  // Fallback to common aspect ratio
                    : videoController.value.aspectRatio,
                child: VideoPlayer(videoController),
              ),
            ),

            // Controls overlay
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildControls(controller, videoController),
            ),
          ],
        );
      },
    );
  }

  Widget _buildControls(ViewerController controller, VideoPlayerController videoController) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withValues(alpha: 0.7),
            Colors.transparent,
          ],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Progress bar
          VideoProgressIndicator(
            videoController,
            allowScrubbing: true,
            colors: const VideoProgressColors(
              playedColor: Colors.white,
              bufferedColor: Colors.white24,
              backgroundColor: Colors.white12,
            ),
          ),

          // Play/Pause button
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  iconSize: 64,
                  color: Colors.white,
                  onPressed: controller.togglePlayPause,
                  icon: Icon(
                    controller.isPlaying ? Icons.pause_circle : Icons.play_circle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
