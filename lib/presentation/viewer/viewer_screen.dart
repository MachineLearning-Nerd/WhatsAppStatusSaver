import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'package:path/path.dart' as path;
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:whatsapp_status_saver/core/constants/app_constants.dart';
import 'package:whatsapp_status_saver/core/utils/date_formatter.dart';
import 'package:whatsapp_status_saver/data/models/status_item.dart';
import 'package:whatsapp_status_saver/presentation/viewer/viewer_controller.dart';
import 'package:whatsapp_status_saver/presentation/viewer/widgets/image_viewer.dart';
import 'package:whatsapp_status_saver/presentation/viewer/widgets/video_viewer.dart';

/// Full-screen viewer for WhatsApp status
class ViewerScreen extends StatefulWidget {
  const ViewerScreen({super.key});

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  bool _isInitializing = false;
  bool? _didSaveStatus;

  @override
  void initState() {
    super.initState();
    // Defer initialization until after first frame is complete
    // This prevents '!_dirty' framework assertion errors
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initializeController();
      }
    });
  }

  Future<void> _initializeController() async {
    if (_isInitializing) return;
    _isInitializing = true;

    final controller = context.read<ViewerController>();
    if (!controller.isInitialized) {
      await controller.initialize();
    }
    _isInitializing = false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Prevent default pop to handle system back button
      onPopInvokedWithResult: (didPop, result) {
        // Only handle if we're not already popped
        if (didPop) return;
        // Return result when popping - indicating whether status was saved
        Navigator.pop(context, _didSaveStatus == true ? {'saved': true} : null);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context, _didSaveStatus == true ? {'saved': true} : null),
        ),
        actions: [
          Consumer<ViewerController>(
            builder: (context, controller, child) {
              return IconButton(
                icon: const Icon(Icons.save_alt, color: Colors.white),
                onPressed: controller.isSaving
                    ? null
                    : () => _saveStatus(context, controller),
              );
            },
          ),
          Consumer<ViewerController>(
            builder: (context, controller, child) {
              return IconButton(
                icon: const Icon(Icons.share, color: Colors.white),
                onPressed: () => _shareStatus(context, controller),
              );
            },
          ),
        ],
      ),
      body: Consumer<ViewerController>(
        builder: (context, controller, child) {
          if (!controller.isInitialized) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.white),
            );
          }

          return Column(
            children: [
              // Media viewer
              Expanded(
                child: controller.isVideo
                    ? const VideoViewer()
                    : ImageViewer(status: controller.currentStatus),
              ),

              // Status info bar
              _buildStatusBar(controller),
            ],
          );
        },
      ),
      ),
    );
  }

  Widget _buildStatusBar(ViewerController controller) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withValues(alpha: 0.8),
            Colors.transparent,
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              controller.currentStatus.fileName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  controller.isVideo ? Icons.videocam : Icons.image,
                  size: 16,
                  color: Colors.white70,
                ),
                const SizedBox(width: 4),
                Text(
                  controller.currentStatus.type.displayName,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  controller.currentStatus.formattedFileSize,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                Text(
                  DateFormatter.formatDate(
                    controller.currentStatus.createdAt,
                  ),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveStatus(BuildContext context, ViewerController controller) async {
    final result = await controller.saveStatus();

    if (!context.mounted) return;

    if (result['success'] == true) {
      _didSaveStatus = true;
      final savedPath = result['path'] as String;
      final alreadySaved = result['alreadySaved'] == true;

      if (alreadySaved) {
        // File already saved - show existing path
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Already saved: ${path.basename(savedPath)}'),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 5),
            showCloseIcon: true,
            action: SnackBarAction(
              label: 'VIEW',
              textColor: Colors.white,
              onPressed: () async {
                await _validateAndOpenFile(savedPath, context);
              },
            ),
          ),
        );
      } else {
        // Successfully saved
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved to: ${path.basename(savedPath)}'),
            backgroundColor: AppColors.successColor,
            duration: const Duration(seconds: 4),
            showCloseIcon: true,
            action: SnackBarAction(
              label: 'VIEW',
              textColor: Colors.white,
              onPressed: () async {
                await _validateAndOpenFile(savedPath, context);
              },
            ),
          ),
        );
      }
    } else {
      // Show detailed error message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save status. Please check storage permissions.'),
          backgroundColor: AppColors.errorColor,
          duration: Duration(seconds: 4),
          showCloseIcon: true,
        ),
      );
    }
  }

  /// Validate file before attempting to open
  Future<bool> _validateAndOpenFile(String filePath, BuildContext context) async {
    // Remove any leading colons that may appear in paths
    final sanitizedPath = filePath.replaceFirst(RegExp(r'^:+'), '');

    // Debug logging to trace path sanitization
    debugPrint('🔍 _validateAndOpenFile - original: "$filePath"');
    debugPrint('🔍 _validateAndOpenFile - sanitized: "$sanitizedPath"');

    // Check if file exists
    final file = File(sanitizedPath);
    if (!await file.exists()) {
      debugPrint('❌ File not found: $sanitizedPath (original: $filePath)');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File not found. It may have been moved or deleted.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
      return false;
    }

    // Validate file type
    final extension = path.extension(sanitizedPath).toLowerCase();
    final supportedImageTypes = ['.jpg', '.jpeg', '.png', '.webp', '.gif'];
    final supportedVideoTypes = ['.mp4', '.webm', '.mkv'];

    if (!supportedImageTypes.contains(extension) && !supportedVideoTypes.contains(extension)) {
      debugPrint('❌ Unsupported file type: $extension');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unsupported file type: $extension'),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 3),
          ),
        );
      }
      return false;
    }

    // Attempt to open file
    try {
      final result = await OpenFile.open(sanitizedPath);

      if (result.type == ResultType.done) {
        debugPrint('✅ File opened successfully: $sanitizedPath');
        return true;
      } else if (result.type == ResultType.noAppToOpen) {
        debugPrint('❌ No app found to open: $sanitizedPath');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No app found to open this file type.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
        return false;
      } else if (result.type == ResultType.fileNotFound) {
        debugPrint('❌ File not found when opening: $sanitizedPath');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('File not found.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
        return false;
      } else {
        debugPrint('❌ Failed to open file: ${result.message}');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to open file: ${result.message}'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
        return false;
      }
    } catch (e) {
      debugPrint('❌ Error opening file: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening file: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
      return false;
    }
  }

  Future<void> _shareStatus(BuildContext context, ViewerController controller) async {
    try {
      await Share.shareXFiles(
        [XFile(controller.currentStatus.path)],
        subject: 'WhatsApp Status',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sharing: $e'),
            backgroundColor: AppColors.errorColor,
          ),
        );
      }
    }
  }
}
