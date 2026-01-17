import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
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
          // Permission button for MANAGE_EXTERNAL_STORAGE
          Consumer<HomeController>(
            builder: (context, controller, child) {
              if (!controller.hasManageStoragePermission) {
                return IconButton(
                  icon: const Icon(Icons.security),
                  onPressed: () => controller.requestManageStoragePermission(),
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
              if (controller.hasFolderSelected && controller.hasManageStoragePermission) {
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
              onActionPressed: controller.hasManageStoragePermission
                  ? null
                  : () => controller.requestManageStoragePermission(),
            );
          }

          // Show empty state
          if (controller.isEmpty) {
            // Check if user needs to grant MANAGE_EXTERNAL_STORAGE permission
            if (!controller.hasManageStoragePermission) {
              return EmptyStateWidget(
                message: '⚠️ Android 13+ requires "All Files Access" permission to read WhatsApp statuses.\n\nTap the button below to grant this permission.\n\nYou will be redirected to app settings where you need to enable "Allow access to manage all files".',
                icon: Icons.security,
                actionLabel: 'Grant All Files Access',
                onActionPressed: () => controller.requestManageStoragePermission(),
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
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: AppConstants.gridCrossAxisCount,
                crossAxisSpacing: AppConstants.gridSpacing,
                mainAxisSpacing: AppConstants.gridSpacing,
                childAspectRatio: AppConstants.gridAspectRatio,
              ),
              itemCount: controller.statuses.length,
              itemBuilder: (context, index) {
                final status = controller.statuses[index];
                return StatusGridItem(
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

  void _showShareDialog(BuildContext context, dynamic status) {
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
            onPressed: () {
              Navigator.pop(context);
              // TODO: Implement share functionality
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Share feature coming soon!')),
              );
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
}
