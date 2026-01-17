import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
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
  bool _hasStoragePermission = false;
  String? _selectedFolderPath;
  bool _hasFolderSelected = false;

  // Cached set of saved status keys for quick lookup
  // Key format: "filename filesize" to match saved statuses with original WhatsApp statuses
  Set<String> _savedStatusKeys = {};
  bool _isCheckingSavedStatuses = false;
  Completer<void>? _cacheRefreshCompleter;

  /// Get list of statuses
  List<StatusItem> get statuses => _statuses;

  /// Check if currently loading
  bool get isLoading => _isLoading;

  /// Get error message
  String? get errorMessage => _errorMessage;

  /// Check if app has media storage permission
  bool get hasPermission => _hasStoragePermission;

  /// Check if app has storage permission
  bool get hasStoragePermission => _hasStoragePermission;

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

    await _checkStoragePermission();
    if (_hasStoragePermission && _hasFolderSelected) {
      await loadStatuses();
    }
  }

  /// Check and request media storage permission
  /// On Android 11+, requires MANAGE_EXTERNAL_STORAGE to access Android/media/ folder
  Future<void> _checkStoragePermission() async {
    if (!Platform.isAndroid) {
      _hasStoragePermission = true;
      notifyListeners();
      return;
    }

    // Check for MANAGE_EXTERNAL_STORAGE permission (required for Android/media access)
    final hasManageStorage = await _permissionService.hasManageExternalStoragePermission();

    if (hasManageStorage) {
      debugPrint('✅ Has MANAGE_EXTERNAL_STORAGE permission');
      _hasStoragePermission = true;
      notifyListeners();
      return;
    }

    // Request MANAGE_EXTERNAL_STORAGE permission
    debugPrint('⚠️  MANAGE_EXTERNAL_STORAGE permission not granted');
    debugPrint('📱 Requesting MANAGE_EXTERNAL_STORAGE permission...');
    final granted = await _permissionService.requestManageExternalStoragePermission();
    _hasStoragePermission = granted;

    if (!granted) {
      final isPermanentlyDenied = await _permissionService.isManageStoragePermanentlyDenied();
      if (isPermanentlyDenied) {
        debugPrint('❌ MANAGE_EXTERNAL_STORAGE permanently denied');
        _errorMessage = '⚠️ All Files Access permission is required.\n\nPlease enable it in:\nSettings > Apps > WhatsApp Status Saver > Permissions > All Files Access';
      }
    }

    notifyListeners();
  }

  /// Request storage permission explicitly
  Future<void> requestStoragePermission() async {
    await _checkStoragePermission();
  }

  /// Legacy method - kept for compatibility
  Future<void> requestManageStoragePermission() async {
    await _checkStoragePermission();
  }

  /// Load all WhatsApp statuses
  /// Uses direct file I/O (fetchStatusesFromDirectory) which requires MANAGE_EXTERNAL_STORAGE
  Future<void> loadStatuses() async {
    if (!_hasStoragePermission) {
      _errorMessage = '⚠️ All Files Access permission is required.\n\nPlease enable it in:\nSettings > Apps > WhatsApp Status Saver > Permissions > All Files Access';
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
      // Use direct file I/O instead of MediaStore
      // This requires MANAGE_EXTERNAL_STORAGE permission but is much faster
      // and can access Android/media/ folder which MediaStore cannot
      debugPrint('📂 Loading statuses from directory: $_selectedFolderPath');
      _statuses = await _repository.fetchStatusesFromDirectory(
        _selectedFolderPath!,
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

  /// Refresh saved statuses cache with race condition protection
  /// Multiple concurrent calls will wait for the existing refresh to complete
  Future<void> _refreshSavedStatusesCache() async {
    // If already refreshing, wait for the existing operation to complete
    if (_isCheckingSavedStatuses) {
      debugPrint('⏳ Cache refresh already in progress, waiting...');
      await _cacheRefreshCompleter?.future;
      return;
    }

    // Start a new refresh operation
    _isCheckingSavedStatuses = true;
    _cacheRefreshCompleter = Completer<void>();

    try {
      final savedStatuses = await _repository.getSavedStatuses();
      _savedStatusKeys = savedStatuses.map((s) => _generateStatusKey(s)).toSet();
      debugPrint('✅ Saved statuses cache refreshed: ${_savedStatusKeys.length} items');
    } catch (e) {
      debugPrint('❌ Error refreshing saved statuses cache: $e');
    } finally {
      _isCheckingSavedStatuses = false;
      _cacheRefreshCompleter?.complete();
      _cacheRefreshCompleter = null;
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
      final result = await _storageService.saveFolderPath(folderPath);
      if (!result.success) {
        debugPrint('❌ Failed to save folder path: ${result.errorMessage}');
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
    final result = await _storageService.clearPath();
    if (!result.success) {
      debugPrint('⚠️  Warning: ${result.errorMessage}');
    }

    _selectedFolderPath = null;
    _hasFolderSelected = false;
    _statuses = [];
    _errorMessage = null;
    notifyListeners();
    debugPrint('🗑️  Folder selection cleared');
  }
}
