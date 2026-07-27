import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:salinkamay/services/frame_processor.dart';

class CameraService {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  int _selectedCameraIndex = 0;
  bool _isCameraInitialized = false;
  bool _isFlashOn = false;
  bool _isPaused = false;

  final FrameProcessor _frameProcessor = FrameProcessor();


  CameraController? get controller => _controller;
  bool get isInitialized => _isCameraInitialized;
  bool get isFlashOn => _isFlashOn;
  bool get isPaused => _isPaused;

  Future<void> initialize() async {
    if (_isCameraInitialized) return;
    
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        await _onNewCameraSelected(_cameras![_selectedCameraIndex]);
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  Future<void> _onNewCameraSelected(CameraDescription cameraDescription) async {
    // CRITICAL FIX: Set controller to null BEFORE disposing to notify UI immediately
    final oldController = _controller;
    _controller = null;
    _isCameraInitialized = false;

    if (oldController != null) {
      await oldController.dispose();
    }

    _controller = CameraController(
      cameraDescription,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    try {
      await _controller!.initialize();
      _isCameraInitialized = true;
      
      // Start image stream for Phase 3.2.1
      // We check if it's already streaming to avoid exceptions
      if (!_controller!.value.isStreamingImages) {
        await _controller!.startImageStream((CameraImage image) async {
          if (!_isPaused) {
            // Call FrameProcessor for Milestone 3.3
            Uint8List processedImage = await _frameProcessor.processFrame(image);

            // Call AI Service for Milestone 3.4
          }
        });
      }
    } catch (e) {
      debugPrint('Error initializing camera controller: $e');
      _isCameraInitialized = false;
    }
  }

  Future<void> toggleCamera() async {
    // If cameras list is missing, try to fetch it
    if (_cameras == null || _cameras!.isEmpty) {
      _cameras = await availableCameras();
    }

    if (_cameras == null || _cameras!.length < 2) {
      debugPrint('Flip Camera: Not enough cameras found');
      return;
    }

    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras!.length;
    await _onNewCameraSelected(_cameras![_selectedCameraIndex]);
  }

  Future<void> toggleFlash() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    
    try {
      _isFlashOn = !_isFlashOn;
      await _controller!.setFlashMode(_isFlashOn ? FlashMode.torch : FlashMode.off);
    } catch (e) {
      debugPrint('Error toggling flash: $e');
      _isFlashOn = !_isFlashOn; // Revert state on error
    }
  }

  Future<void> togglePause() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    
    try {
      if (_isPaused) {
        await _controller!.resumePreview();
      } else {
        await _controller!.pausePreview();
      }
      _isPaused = !_isPaused;
    } catch (e) {
      debugPrint('Error toggling pause: $e');
    }
  }

  void dispose() {
    _controller?.dispose();
    _controller = null;
    _isCameraInitialized = false;
  }
}
