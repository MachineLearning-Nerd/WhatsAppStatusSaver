import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:whatsapp_status_saver/core/constants/app_constants.dart';
import 'package:whatsapp_status_saver/data/models/status_item.dart';
import 'package:whatsapp_status_saver/presentation/home/home_controller.dart';
import 'package:whatsapp_status_saver/presentation/home/widgets/empty_state_widget.dart';
import 'package:whatsapp_status_saver/presentation/home/widgets/status_grid_item.dart';
import 'package:whatsapp_status_saver/routes/app_routes.dart';

/// Home screen displaying WhatsApp statuses in grid
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Initialize controller after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeController>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Consumer<HomeController>(
          builder: (context, controller, child) {
            final folderName = controller.folderName;
            return Text(
              folderName != null
                  ? '${AppConstants.appName} - $folderName'
                  : AppConstants.appName,
              overflow: TextOverflow.ellipsis,
            );
          },
        ),
        actions: [
          // Permission button for all files access
          Consumer<HomeController>(
            builder: (context, controller, child) {
              if (!controller.hasStoragePermission) {
                return IconButton(
                  icon: const Icon(Icons.security),
                  onPressed: () => _showPermissionDialog(context, controller),
                  tooltip: 'Grant All Files Access',
                  color: Colors.orange,
                );
              }
              return const SizedBox.shrink();
            },
          ),
          // Change folder button (only show when folder is selected)
          Consumer<HomeController>(
            builder: (context, controller, child) {
              if (controller.hasFolderSelected && controller.hasStoragePermission) {
                return IconButton(
                  icon: const Icon(Icons.folder_open),
                  onPressed: () => _selectWhatsAppFolder(controller),
                  tooltip: 'Change Folder',
                );
              }
              return const SizedBox.shrink();
            },
          ),
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<HomeController>().refresh();
            },
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Consumer<HomeController>(
        builder: (context, controller, child) {
          // Show loading indicator
          if (controller.isLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // Show error state
          if (controller.errorMessage != null && controller.isEmpty) {
            return EmptyStateWidget(
              message: controller.errorMessage!,
              icon: Icons.error_outline,
              actionLabel: 'Grant Permission',
              onActionPressed: controller.hasStoragePermission
                  ? null
                  : () => controller.requestStoragePermission(),
            );
          }

          // Show empty state
          if (controller.isEmpty) {
            // Check if user needs to grant All Files Access permission
            if (!controller.hasStoragePermission) {
              return EmptyStateWidget(
                message: '⚠️ All Files Access permission is required.\n\nThis app needs to access WhatsApp status files stored in:\nAndroid/media/com.whatsapp.w4b/\n\nThis folder is not accessible with standard media permissions.',
                icon: Icons.security,
                actionLabel: 'Grant All Files Access',
                onActionPressed: () => _showPermissionDialog(context, controller),
              );
            }

            // Check if no folder has been selected
            if (!controller.hasFolderSelected) {
              return EmptyStateWidget(
                message: 'No WhatsApp statuses found.\n\n⚠️ Please select your WhatsApp Status folder.\n\nTap the button below to select:\nAndroid/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses',
                icon: Icons.folder_open,
                actionLabel: '📁 Select WhatsApp Folder',
                onActionPressed: () => _selectWhatsAppFolder(controller),
              );
            }

            // Folder is selected but no statuses found
            return EmptyStateWidget(
              message: 'No statuses found in the selected folder.\n\n💡 Make sure you have viewed some statuses in WhatsApp Business first.',
              icon: Icons.photo_library_outlined,
              actionLabel: 'Change Folder',
              onActionPressed: () => _selectWhatsAppFolder(controller),
            );
          }

          // Show status grid
          return RefreshIndicator(
            onRefresh: controller.refresh,
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              // Preload offscreen items for smoother scrolling
              cacheExtent: AppConstants.gridViewCacheExtent,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: AppConstants.gridCrossAxisCount,
                crossAxisSpacing: AppConstants.gridSpacing,
                mainAxisSpacing: AppConstants.gridSpacing,
                childAspectRatio: AppConstants.gridAspectRatio,
              ),
              itemCount: controller.statuses.length,
              itemBuilder: (context, index) {
                final status = controller.statuses[index];
                // Use ValueKey to prevent unnecessary rebuilds when data changes
                return StatusGridItem(
                  key: ValueKey(status.path),
                  status: status,
                  isDownloaded: controller.isStatusSaved(status),
                  onTap: () async {
                    final result = await Navigator.pushNamed(
                      context,
                      AppRoutes.viewer,
                      arguments: {
                        'status': status,
                        'statuses': controller.statuses,
                        'currentIndex': index,
                      },
                    );

                    // Refresh download indicators if status was saved
                    if (result != null && result is Map && result['saved'] == true) {
                      controller.refreshDownloadIndicators();
                    }
                  },
                  onLongPress: () => _showShareDialog(context, status),
                  onDownloadTap: () => _handleDownloadAction(controller, status),
                );
              },
            ),
          );
        },
      ),
    );
  }

  void _showShareDialog(BuildContext context, StatusItem status) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Share Status'),
        content: const Text('Do you want to share this status?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              try {
                await Share.shareXFiles(
                  [XFile(status.path)],
                  subject: 'WhatsApp Status',
                );
              } catch (e) {
                if (mounted) {
                  scaffoldMessenger.showSnackBar(
                    SnackBar(content: Text('Error sharing: $e')),
                  );
                }
              }
            },
            child: const Text('Share'),
          ),
        ],
      ),
    );
  }

  Future<void> _selectWhatsAppFolder(HomeController controller) async {
    try {
      String? selectedDirectory = await FilePicker.platform.getDirectoryPath();

      if (selectedDirectory != null) {
        debugPrint('Selected directory: $selectedDirectory');

        // Check if the selected directory is the WhatsApp status folder
        if (selectedDirectory.contains('WhatsApp') &&
            selectedDirectory.contains('.Statuses')) {
          // Save the folder path and load statuses
          final success = await controller.selectFolder(selectedDirectory);

          if (success) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('✅ Folder selected! Loading statuses...'),
                  duration: Duration(seconds: 2),
                  backgroundColor: Colors.green,
                ),
              );
            }
          } else {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('❌ Failed to save folder selection'),
                  backgroundColor: AppColors.errorColor,
                ),
              );
            }
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('⚠️ Please select the WhatsApp .Statuses folder'),
                backgroundColor: AppColors.errorColor,
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error selecting directory: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: AppColors.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _handleDownloadAction(HomeController controller, StatusItem status) async {
    if (controller.isStatusSaved(status)) {
      // Show already downloaded message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status already downloaded')),
        );
      }
    } else {
      // Download the status
      final result = await controller.saveStatus(status);
      if (result != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status downloaded successfully')),
        );
      }
    }
  }

  /// Show permission explanation dialog and request MANAGE_EXTERNAL_STORAGE permission
  void _showPermissionDialog(BuildContext context, HomeController controller) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.security, color: Colors.orange),
            SizedBox(width: 8),
            Expanded(child: Text('All Files Access Required')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Why is this permission needed?',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                'This app needs "All Files Access" permission to read WhatsApp status files from:',
              ),
              SizedBox(height: 4),
              Text(
                'Android/media/com.whatsapp.w4b/',
                style: TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
              SizedBox(height: 12),
              Text(
                'This folder is NOT indexed by Android\'s MediaStore, so standard media permissions cannot access it.',
                style: TextStyle(fontSize: 13),
              ),
              SizedBox(height: 12),
              Text(
                '• The permission is ONLY used for accessing WhatsApp status files\n• Your personal data is safe\n• You can revoke this permission at any time',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await controller.requestStoragePermission();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Grant Permission'),
          ),
        ],
      ),
    );
  }
}
