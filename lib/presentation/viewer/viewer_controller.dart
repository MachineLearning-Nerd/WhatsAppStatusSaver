import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import 'package:whatsapp_status_saver/data/models/status_item.dart';
import 'package:whatsapp_status_saver/data/repositories/status_repository.dart';

/// Controller for viewer screen state management
class ViewerController extends ChangeNotifier {
  final StatusRepository _repository = StatusRepository();

  StatusItem _currentStatus;
  VideoPlayerController? _videoController;
  bool _isInitialized = false;
  bool _isPlaying = false;
  bool _isSaving = false;
  bool _isBuffering = false;
  double _bufferingProgress = 0.0;

  ViewerController({
    required StatusItem currentStatus,
  }) : _currentStatus = currentStatus;

  /// Get current status
  StatusItem get currentStatus => _currentStatus;

  /// Get video controller if status is video
  VideoPlayerController? get videoController => _videoController;

  /// Check if video player is initialized
  bool get isInitialized => _isInitialized;

  /// Check if video is playing
  bool get isPlaying => _isPlaying;

  /// Check if currently saving
  bool get isSaving => _isSaving;

  /// Check if status is video
  bool get isVideo => _currentStatus.isVideo;

  /// Check if video is buffering
  bool get isBuffering => _isBuffering;

  /// Get buffering progress (0.0 to 1.0)
  double get bufferingProgress => _bufferingProgress;

  /// Initialize controller
  Future<void> initialize() async {
    if (_currentStatus.isVideo) {
      await _initializeVideo();
    } else {
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// Initialize video player with non-blocking buffering
  Future<void> _initializeVideo() async {
    try {
      _isBuffering = true;
      _bufferingProgress = 0.0;
      notifyListeners();

      _videoController = VideoPlayerController.file(
        File(_currentStatus.path),
      );

      // Non-blocking initialization with progress updates
      final initializationFuture = _videoController!.initialize();

      // Show progress updates while initializing
      const progressSteps = 10;
      for (int i = 0; i < progressSteps; i++) {
        await Future.delayed(const Duration(milliseconds: 100));
        if (_isInitialized) break; // Early exit if initialized

        _bufferingProgress = (i + 1) / progressSteps;
        notifyListeners();
      }

      // Wait for actual initialization to complete
      await initializationFuture;
      _isBuffering = false;
      _isInitialized = true;

      // Add listener to track play state
      _videoController!.addListener(_onVideoStateChanged);

      // Auto-play video on initialization
      _videoController!.play();
      _isPlaying = true;

      notifyListeners();
    } catch (e) {
      debugPrint('Error initializing video: $e');
      _isBuffering = false;
      _isInitialized = true; // Still mark as initialized to show error
      notifyListeners();
    }
  }

  /// Handle video state changes
  void _onVideoStateChanged() {
    if (_videoController == null) return;

    final wasPlaying = _isPlaying;
    _isPlaying = _videoController!.value.isPlaying;

    if (wasPlaying != _isPlaying) {
      notifyListeners();
    }
  }

  /// Toggle video play/pause
  void togglePlayPause() {
    if (_videoController == null) return;

    if (_isPlaying) {
      _videoController!.pause();
    } else {
      _videoController!.play();
    }
  }

  /// Update current status
  void updateStatus(StatusItem newStatus) {
    if (_currentStatus == newStatus) return;

    // Properly dispose old video controller to prevent memory leaks
    _disposeVideoController();

    _currentStatus = newStatus;
    _isInitialized = false;
    _isPlaying = false;
    _isBuffering = false;
    _bufferingProgress = 0.0;

    notifyListeners();

    // Initialize new status
    initialize();
  }

  /// Properly dispose video controller
  void _disposeVideoController() {
    if (_videoController != null) {
      _videoController!.removeListener(_onVideoStateChanged);
      _videoController!.pause();
      _videoController!.dispose();
      _videoController = null;
      debugPrint('✅ Video controller disposed');
    }
  }

  /// Save status to device
  /// Returns Map with 'success' key and optional 'path'/'alreadySaved' keys
  Future<Map<String, dynamic>> saveStatus() async {
    if (_isSaving) return {'success': false};

    _isSaving = true;
    notifyListeners();

    try {
      final savedPath = await _repository.saveStatus(_currentStatus);

      if (savedPath == null) {
        return {'success': false};
      }

      // Check if already saved (path starts with 'ALREADY_SAVED:')
      if (savedPath.startsWith('ALREADY_SAVED:')) {
        final actualPath = savedPath.substring(13) // Remove prefix
            .replaceFirst(RegExp(r'^:+'), ''); // Remove any leading colons

        // Debug logging to trace path values
        debugPrint('🔍 savedPath (raw): "$savedPath"');
        debugPrint('🔍 actualPath (after substring): "$actualPath"');
        debugPrint('🔍 actualPath.length: ${actualPath.length}');

        return {
          'success': true,
          'alreadySaved': true,
          'path': actualPath,
        };
      }

      return {
        'success': true,
        'path': savedPath,
      };
    } catch (e) {
      debugPrint('Error saving status: $e');
      return {'success': false};
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Share status
  Future<void> shareStatus() async {
    // TODO: Implement share functionality
    debugPrint('Share status: ${_currentStatus.path}');
  }

  @override
  void dispose() {
    _disposeVideoController();
    super.dispose();
  }
}
