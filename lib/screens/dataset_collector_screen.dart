import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/services/dataset_service.dart';
import 'package:salinkamay/services/dataset_quality_service.dart';
import 'package:salinkamay/services/camera_service.dart';

class DatasetCollectorScreen extends StatefulWidget {
  const DatasetCollectorScreen({super.key});

  @override
  State<DatasetCollectorScreen> createState() => _DatasetCollectorScreenState();
}

class _DatasetCollectorScreenState extends State<DatasetCollectorScreen> {
  final DatasetService _datasetService = DatasetService();
  final DatasetQualityService _qualityService = DatasetQualityService();
  final CameraService _cameraService = CameraService();
  
  bool _isCameraInitialized = false;

  final List<String> _signs = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M', 'N', 'NG', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
    '0', '1', '2', '3', '4', '5', '6', '7', '8', '9',
    'KAMUSTA', 'MAGANDANG_UMAGA', 'MAGANDANG_HAPON', 'MAGANDANG_GABI', 'PAALAM', 'SALAMAT', 'WALANG_ANUMAN', 'IKINALULUGOD_KITANG_MAKILALA', 'KUMUSTA_KA',
    'OO', 'HINDI', 'PAKIUSAP', 'PAUMANHIN', 'TULONG', 'TIGIL', 'UMALIS', 'HALIKA', 'MAGHINTAY', 'TAPOS', 'MULI', 'BUKSAN', 'ISARA', 'SIMULA', 'WAKAS', 'KALIWA', 'KANAN', 'ITAAS', 'IBABA',
    'SUNOG', 'PULIS', 'AMBULANSYA', 'DOKTOR', 'OSPITAL', 'PANGANIB', 'LINDOL', 'BAHA', 'LUMIKAS', 'TAWAG',
    'MAG_AARAL', 'GURO', 'SILID_ARALAN', 'AKLAT', 'KUWADERNO', 'BOLPEN', 'LAPIS', 'PAMBURA', 'BAG', 'KOMPYUTER', 'TIPUHAN', 'MOUSE', 'PROYEKTOR', 'PISARA', 'PAGSUSULIT', 'MAIKLING_PAGSUSULIT', 'TAKDANG_ARALIN', 'GAWAIN', 'ARALIN', 'AGHAM', 'MATEMATIKA', 'INGLES', 'FILIPINO', 'PAGDALO', 'MARKA', 'PAARALAN', 'AKLATAN', 'LABORATORYO'
  ];

  String? _selectedSign;
  int _capturedCount = 0;
  final int _targetCount = 300;
  
  QualityResult? _qualityResult;
  bool _isProcessingFrame = false;

  @override
  void initState() {
    super.initState();
    _selectedSign = _signs.first;
    _initializeCamera();
    _updateCapturedCount();
  }

  Future<void> _initializeCamera() async {
    await _cameraService.initialize();
    
    if (_cameraService.controller != null && _cameraService.controller!.value.isInitialized) {
      // Important: Stop the service's default stream before starting our custom quality analysis stream
      if (_cameraService.controller!.value.isStreamingImages) {
        await _cameraService.controller!.stopImageStream();
      }

      await _cameraService.controller!.startImageStream((CameraImage image) {
        if (!_isProcessingFrame) {
          _isProcessingFrame = true;
          final result = _qualityService.analyzeQuality(image);
          if (mounted) {
            setState(() {
              _qualityResult = result;
              _isCameraInitialized = true;
            });
          }
          _isProcessingFrame = false;
        }
      });
    }
  }

  void _handleToggleCamera() async {
    try {
      // 1. Mark as uninitialized to IMMEDIATELY remove CameraPreview from widget tree
      if (mounted) {
        setState(() {
          _isCameraInitialized = false;
        });
      }

      // 2. Small delay to ensure the UI has rebuilt and removed the old CameraPreview
      // before we actually dispose the controller in the service.
      await Future.delayed(const Duration(milliseconds: 100));

      await _cameraService.toggleCamera();
      
      // After toggling, we need to stop the new controller's default stream 
      // and re-attach our quality analysis stream
      if (_cameraService.controller != null && _cameraService.controller!.value.isInitialized) {
        if (_cameraService.controller!.value.isStreamingImages) {
          await _cameraService.controller!.stopImageStream();
        }

        await _cameraService.controller!.startImageStream((CameraImage image) {
          if (!_isProcessingFrame) {
            _isProcessingFrame = true;
            final result = _qualityService.analyzeQuality(image);
            if (mounted) {
              setState(() {
                _qualityResult = result;
                _isCameraInitialized = true; // Mark as ready now
              });
            }
            _isProcessingFrame = false;
          }
        });
      }
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Error toggling camera: $e');
      if (mounted) {
        setState(() {
          _isCameraInitialized = false;
        });
      }
    }
  }

  void _handleToggleFlash() async {
    await _cameraService.toggleFlash();
    if (mounted) setState(() {});
  }

  Future<void> _updateCapturedCount() async {
    if (_selectedSign == null) return;
    final count = await _datasetService.countImages(_selectedSign!);
    if (mounted) {
      setState(() {
        _capturedCount = count;
      });
    }
  }

  Future<void> _takePicture() async {
    if (_cameraService.controller == null || !_cameraService.controller!.value.isInitialized || _selectedSign == null) return;
    if (_qualityResult != null && !_qualityResult!.isAcceptable) return;

    try {
      final XFile image = await _cameraService.controller!.takePicture();
      
      try {
        final fileName = await _datasetService.saveImage(_selectedSign!, File(image.path));
        await _updateCapturedCount();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Image Saved: $fileName'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppTheme.accentBlue,
              duration: const Duration(seconds: 1),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Storage Error: $e'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error capturing image: $e');
    }
  }

  @override
  void dispose() {
    _cameraService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
      appBar: _buildAppBar(isDark),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildSignSelector(isDark),
              const SizedBox(height: 24),
              _buildCameraPreview(isDark),
              const SizedBox(height: 24),
              _buildQualityAssistant(isDark),
              const SizedBox(height: 32),
              _buildProgressIndicator(isDark),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isDark) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(80),
      child: Container(
        decoration: BoxDecoration(
          gradient: isDark 
            ? AppTheme.darkGradient 
            : const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFF0D47A1), Color(0xFF1565C0)],
              ),
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(25),
            bottomRight: Radius.circular(25),
          ),
        ),
        child: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            'Dataset Collector',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
    );
  }

  Widget _buildSignSelector(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedSign,
          isExpanded: true,
          icon: Icon(Icons.keyboard_arrow_down_rounded, color: isDark ? AppTheme.accentBlue : const Color(0xFF1565C0)),
          dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(15),
          items: _signs.map((String sign) {
            return DropdownMenuItem<String>(
              value: sign,
              child: Text(
                sign,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            );
          }).toList(),
          onChanged: (String? newValue) {
            setState(() {
              _selectedSign = newValue;
            });
            _updateCapturedCount();
          },
        ),
      ),
    );
  }

  Widget _buildCameraPreview(bool isDark) {
    final controller = _cameraService.controller;
    final bool isReady = _isCameraInitialized && 
                         controller != null && 
                         controller.value.isInitialized;

    return AspectRatio(
      aspectRatio: 3 / 4,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: isDark ? AppTheme.accentBlue.withValues(alpha: 0.3) : const Color(0xFF1565C0).withValues(alpha: 0.2),
            width: 2,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // BEST PRACTICE FIX: 
              // 1. Check controller strictly
              // 2. Use a unique Key (ValueKey) to force widget disposal/recreation
              if (isReady && controller != null)
                CameraPreview(
                  controller,
                  key: ValueKey(controller.hashCode),
                )
              else
                Container(
                  color: isDark ? Colors.black26 : Colors.black.withOpacity(0.05),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.refresh_rounded, size: 50, color: isDark ? Colors.white24 : Colors.black12),
                        const SizedBox(height: 16),
                        Text('Switching Camera...', style: TextStyle(color: isDark ? Colors.white38 : Colors.black26, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              
              if (isReady)
                _buildQualityGuides(isDark),

              // Camera Controls Overlay (Top Right)
              if (isReady)
                Positioned(
                  top: 16,
                  right: 16,
                  child: Column(
                    children: [
                      _buildPreviewCircleButton(
                        icon: _cameraService.isFlashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                        onPressed: _handleToggleFlash,
                        isActive: _cameraService.isFlashOn,
                      ),
                      const SizedBox(height: 12),
                      _buildPreviewCircleButton(
                        icon: Icons.flip_camera_ios_rounded,
                        onPressed: _handleToggleCamera,
                      ),
                      const SizedBox(height: 12),
                      _buildPreviewCircleButton(
                        icon: Icons.camera_alt_rounded,
                        onPressed: _takePicture,
                        isActive: _qualityResult?.isAcceptable ?? false,
                        activeColor: Colors.green,
                      ),
                      const SizedBox(height: 12),
                      _buildPreviewCircleButton(
                        icon: Icons.undo_rounded,
                        onPressed: _handleUndoCapture,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleUndoCapture() async {
    if (_selectedSign == null) return;

    final latestFile = await _datasetService.getLatestImage(_selectedSign!);

    if (latestFile == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No images to delete.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    final fileName = latestFile.path.split(Platform.pathSeparator).last;

    if (mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Undo Last Capture'),
          content: Text('Are you sure you want to delete the latest image: $fileName?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                final success = await _datasetService.deleteImage(latestFile);
                if (success) {
                  await _updateCapturedCount();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Deleted: $fileName'),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: AppTheme.accentBlue,
                      ),
                    );
                  }
                }
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildPreviewCircleButton({
    required IconData icon, 
    required VoidCallback onPressed, 
    bool isActive = false,
    Color? activeColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black45,
        shape: BoxShape.circle,
        border: Border.all(
          color: isActive ? (activeColor ?? Colors.yellow) : Colors.transparent, 
          width: 1.5
        ),
      ),
      child: IconButton(
        icon: Icon(
          icon, 
          color: isActive ? (activeColor ?? Colors.yellow) : Colors.white, 
          size: 20
        ),
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildQualityGuides(bool isDark) {
    return Stack(
      children: [
        Center(
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 2),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        Positioned(
          bottom: 20,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Center hand inside the frame',
                style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQualityAssistant(bool isDark) {
    final score = _qualityResult?.totalScore ?? 0.0;
    final isAcceptable = _qualityResult?.isAcceptable ?? false;
    final reason = _qualityResult != null ? _qualityService.getReason(_qualityResult!) : "";

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 15, spreadRadius: 2),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Quality Assistant', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: (isAcceptable ? Colors.green : Colors.orange).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${(score * 100).toInt()}%',
                  style: TextStyle(color: isAcceptable ? Colors.green : Colors.orange, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildQualityIndicator('Lighting', _qualityResult?.lighting ?? 0.0, isDark),
          _buildTextIndicator(
            'Sharpness', 
            _qualityResult?.sharpnessStatus ?? "Ready", 
            isDark,
            isGood: (_qualityResult?.sharpness ?? 1.0) > 0.7
          ),
          _buildQualityIndicator('Position', (_qualityResult?.distance ?? 1.0 + (_qualityResult?.centering ?? 1.0)) / 2, isDark),
          _buildTextIndicator(
            'Background', 
            "Plain recommended", 
            isDark, 
            subtitle: _qualityResult?.backgroundRecommendation,
            isGood: (_qualityResult?.background ?? 1.0) > 0.7
          ),
          
          if (!isAcceptable && _qualityResult != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                reason,
                style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQualityIndicator(String label, double value, bool isDark) {
    Color color = value > 0.8 ? Colors.green : (value > 0.4 ? Colors.orange : Colors.red);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 80, child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey))),
          Expanded(
            child: LinearProgressIndicator(
              value: value,
              minHeight: 4,
              backgroundColor: isDark ? Colors.white10 : Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(width: 8),
          Icon(value > 0.7 ? Icons.check_circle_rounded : Icons.info_outline_rounded, size: 14, color: color),
        ],
      ),
    );
  }

  Widget _buildTextIndicator(String label, String status, bool isDark, {String? subtitle, bool isGood = true}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(width: 80, child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey))),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(status, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                if (subtitle != null)
                  Text(subtitle, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
              ],
            ),
          ),
          Icon(
            isGood ? Icons.check_circle_rounded : Icons.info_outline_rounded, 
            size: 14, 
            color: isGood ? Colors.green : Colors.orange
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator(bool isDark) {
    return Column(
      children: [
        const Text('Images Captured', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 8),
        Text(
          '$_capturedCount / $_targetCount',
          style: TextStyle(
            fontSize: 42,
            fontWeight: FontWeight.w900,
            color: isDark ? AppTheme.accentBlue : const Color(0xFF0D47A1),
          ),
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: _capturedCount / _targetCount,
            minHeight: 12,
            backgroundColor: isDark ? Colors.white10 : Colors.white,
            valueColor: AlwaysStoppedAnimation<Color>(isDark ? AppTheme.accentBlue : const Color(0xFF1565C0)),
          ),
        ),
      ],
    );
  }
}
