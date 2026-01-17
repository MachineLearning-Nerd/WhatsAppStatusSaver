import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:whatsapp_status_saver/data/models/status_item.dart';
import 'package:whatsapp_status_saver/data/repositories/status_repository.dart';
import 'package:whatsapp_status_saver/data/services/permission_service.dart';
import 'package:whatsapp_status_saver/data/services/storage_service.dart';

/// Controller for home screen state management
class HomeController extends ChangeNotifier {
  final StatusRepository _repository = StatusRepository();
  final PermissionService _permissionService = PermissionService();
  final StorageService _storageService = StorageService();

  List<StatusItem> _statuses = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasManageStoragePermission = false;
  String? _selectedFolderPath;
  bool _hasFolderSelected = false;

  // Cached set of saved status keys for quick lookup
  // Key format: "filename filesize" to match saved statuses with original WhatsApp statuses
  Set<String> _savedStatusKeys = {};
  bool _isCheckingSavedStatuses = false;

  /// Get list of statuses
  List<StatusItem> get statuses => _statuses;

  /// Check if currently loading
  bool get isLoading => _isLoading;

  /// Get error message
  String? get errorMessage => _errorMessage;

  /// Check if app has permission (legacy - kept for compatibility)
  bool get hasPermission => _hasManageStoragePermission;

  /// Check if app has MANAGE_EXTERNAL_STORAGE permission
  bool get hasManageStoragePermission => _hasManageStoragePermission;

  /// Check if list is empty
  bool get isEmpty => _statuses.isEmpty;

  /// Get the selected folder path
  String? get selectedFolderPath => _selectedFolderPath;

  /// Check if a folder has been selected
  bool get hasFolderSelected => _hasFolderSelected;

  /// Get folder name for display
  String? get folderName {
    if (_selectedFolderPath == null) return null;
    final parts = _selectedFolderPath!.split('/');
    return parts.isNotEmpty ? parts.last : null;
  }

  /// Get set of saved status paths
  Set<String> get savedStatusPaths => _savedStatusKeys;

  /// Generate a unique key for a status item based on filename and file size
  /// This allows matching between original WhatsApp statuses and saved copies
  String _generateStatusKey(StatusItem status) {
    // Remove timestamp suffix from filename for matching (e.g., "IMG_1234567890.jpg" -> "IMG.jpg")
    final baseFileName = status.fileName.replaceAll(RegExp(r'_\d{10,13}\.'), '.');
    return '${baseFileName}_${status.fileSize}';
  }

  /// Check if a specific status is saved
  bool isStatusSaved(StatusItem status) {
    final key = _generateStatusKey(status);
    return _savedStatusKeys.contains(key);
  }

  /// Initialize and load statuses
  Future<void> initialize() async {
    // Check if a folder was previously selected
    _selectedFolderPath = await _storageService.getFolderPath();
    _hasFolderSelected = _selectedFolderPath != null && _selectedFolderPath!.isNotEmpty;

    if (_hasFolderSelected) {
      debugPrint('📁 Found saved folder: $_selectedFolderPath');
    }

    await _checkManageStoragePermission();
    if (_hasManageStoragePermission && _hasFolderSelected) {
      await loadStatuses();
    }
  }

  /// Check and request MANAGE_EXTERNAL_STORAGE permission
  Future<void> _checkManageStoragePermission() async {
    _hasManageStoragePermission = await _permissionService.hasManageStoragePermission();

    if (!_hasManageStoragePermission) {
      final status = await _permissionService.requestManageStoragePermission();
      _hasManageStoragePermission = status == PermissionStatus.granted;
    }

    notifyListeners();
  }

  /// Request MANAGE_EXTERNAL_STORAGE permission explicitly
  Future<void> requestManageStoragePermission() async {
    await _checkManageStoragePermission();
  }

  /// Load all WhatsApp statuses
  Future<void> loadStatuses() async {
    if (!_hasManageStoragePermission) {
      _errorMessage = 'Manage storage permission not granted. Please grant All Files Access permission.';
      notifyListeners();
      return;
    }

    // If no folder is selected, show prompt to select folder
    if (!_hasFolderSelected) {
      _errorMessage = null;
      _statuses = [];
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Use the saved folder path for direct file I/O
      _statuses = await _repository.fetchWhatsAppStatuses(
        directoryPath: _selectedFolderPath,
      );

      if (_statuses.isEmpty) {
        _errorMessage = 'No statuses found. Make sure WhatsApp has statuses.';
      }

      // Refresh saved statuses cache
      await _refreshSavedStatusesCache();
    } catch (e) {
      _errorMessage = 'Error loading statuses: $e';
      debugPrint('Error loading statuses: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Refresh statuses
  Future<void> refresh() async {
    await loadStatuses();
  }

  /// Refresh only the download indicators cache
  /// Does NOT re-fetch WhatsApp statuses - much faster than full refresh
  Future<void> refreshDownloadIndicators() async {
    await _refreshSavedStatusesCache();
    notifyListeners();
  }

  /// Request permissions again (legacy method - kept for compatibility)
  Future<void> requestPermissions() async {
    await requestManageStoragePermission();
  }

  /// Refresh saved statuses cache
  Future<void> _refreshSavedStatusesCache() async {
    if (_isCheckingSavedStatuses) return;

    _isCheckingSavedStatuses = true;
    try {
      final savedStatuses = await _repository.getSavedStatuses();
      _savedStatusKeys = savedStatuses.map((s) => _generateStatusKey(s)).toSet();
    } finally {
      _isCheckingSavedStatuses = false;
    }
  }

  /// Save status to device
  Future<String?> saveStatus(StatusItem status) async {
    try {
      final savedPath = await _repository.saveStatus(status);

      // Refresh download indicators after saving (lightweight - no full reload)
      if (savedPath != null) {
        await refreshDownloadIndicators();
      }

      return savedPath;
    } catch (e) {
      debugPrint('Error saving status: $e');
      return null;
    }
  }

  /// Check if WhatsApp is installed
  Future<bool> isWhatsAppInstalled() async {
    return await _repository.isWhatsAppInstalled();
  }

  /// Select and save the WhatsApp folder path
  Future<bool> selectFolder(String folderPath) async {
    try {
      // Validate the folder path
      if (folderPath.isEmpty) {
        debugPrint('❌ Empty folder path provided');
        return false;
      }

      // Save the folder path
      final saved = await _storageService.saveFolderPath(folderPath);
      if (!saved) {
        debugPrint('❌ Failed to save folder path');
        return false;
      }

      // Update state
      _selectedFolderPath = folderPath;
      _hasFolderSelected = true;

      debugPrint('✅ Folder path saved: $folderPath');

      // Load statuses from the selected folder
      await loadStatuses();

      return true;
    } catch (e) {
      debugPrint('❌ Error selecting folder: $e');
      return false;
    }
  }

  /// Clear the selected folder
  Future<void> clearFolderSelection() async {
    await _storageService.clearPath();
    _selectedFolderPath = null;
    _hasFolderSelected = false;
    _statuses = [];
    _errorMessage = null;
    notifyListeners();
    debugPrint('🗑️  Folder selection cleared');
  }
}
