import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/widgets/custom_bottom_nav.dart';
import 'package:salinkamay/services/camera_service.dart';
import 'package:salinkamay/controllers/timer_controller.dart';
import 'package:salinkamay/widgets/timer_bottom_sheet.dart';
import 'package:salinkamay/widgets/countdown_overlay.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {

  final CameraService _cameraService = CameraService();
  
  // Example recognized words
  final List<String> _recognizedWords = ['Kumusta', 'Ako', 'Naghahanap', 'Ng', 'Trabaho'];

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    await _cameraService.initialize();
    if (mounted) {
      setState(() {});
    }
  }

  void _handleToggleCamera() async {
    await _cameraService.toggleCamera();
    if (mounted) {
      setState(() {});
    }
  }

  void _handleToggleFlash() async {
    await _cameraService.toggleFlash();
    if (mounted) {
      setState(() {});
    }
  }

  void _handleTogglePause() async {
    await _cameraService.togglePause();
    if (mounted) {
      setState(() {});
    }
  }

  void _handleCapture() {
    final timerController = Provider.of<TimerController>(context, listen: false);
    
    if (timerController.selectedDuration == TimerDuration.off) {
      _executeCapture();
    } else {
      timerController.startCountdown(
        onFinished: () => _executeCapture(),
      );
    }
  }

  void _executeCapture() {
    // Current translation logic or capture animation
    debugPrint('Capture Executed!');
  }

  void _showTimerOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => const TimerBottomSheet(),
    );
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
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            // 1. Camera Preview Section
            _buildCameraPreview(isDark),
            
            const SizedBox(height: 24),
            
            // 2. Camera Controls Section
            _buildCameraControls(isDark),
            
            const SizedBox(height: 32),
            
            // 3. Recognized Words Card
            _buildRecognizedWordsCard(isDark),
            
            const SizedBox(height: 20),
            
            // 4. AI Generated Sentence Card
            _buildAISentenceCard(isDark),
            
            const SizedBox(height: 20),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomNav(currentIndex: 1),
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
          title: const Column(
            children: [
              Text('Camera Translator', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              Text('FSL to Text/Voice', style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: Colors.white70)),
            ],
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
              onPressed: () {},
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraPreview(bool isDark) {
    final size = MediaQuery.of(context).size;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      height: size.height * 0.45,
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
        borderRadius: BorderRadius.circular(28),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Camera Preview or Placeholder
            if (_cameraService.isInitialized && _cameraService.controller != null)
              SizedBox.expand(
                child: CameraPreview(_cameraService.controller!),
              )
            else
              const Center(
                child: Icon(Icons.camera_alt_rounded, size: 80, color: Colors.black12),
              ),
            
            // Blue Corner Guides
            _buildCornerGuides(),

            Positioned(
              top: 16,
              right: 16,
              child: Consumer<TimerController>(
                builder: (context, timerController, child) {
                  final isCountingDown = timerController.isCountingDown;
                  return Column(
                    children: [
                      _buildPreviewCircleButton(
                        icon: _cameraService.isFlashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                        onPressed: isCountingDown ? () {} : _handleToggleFlash,
                        isActive: _cameraService.isFlashOn,
                      ),
                      const SizedBox(height: 12),
                      _buildPreviewCircleButton(
                        icon: Icons.flip_camera_ios_rounded,
                        onPressed: isCountingDown ? () {} : _handleToggleCamera,
                      ),
                      const SizedBox(height: 12),
                      _buildPreviewCircleButton(
                        icon: timerController.selectedDuration == TimerDuration.off
                            ? Icons.timer_outlined
                            : Icons.timer,
                        onPressed: isCountingDown ? () {} : _showTimerOptions,
                        isActive: timerController.selectedDuration != TimerDuration.off,
                        activeColor: const Color(0xFF00C853),
                      ),
                    ],
                  );
                },
              ),
            ),
            
            // Countdown Overlay
            const CountdownOverlay(),

            // Bottom-Center: Instructions
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.auto_awesome, color: Color(0xFF1565C0), size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Show your sign to the camera',
                        style: TextStyle(color: Colors.black87, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCornerGuides() {
    return Stack(
      children: [
        Positioned(top: 20, left: 20, child: _buildCorner(0)),
        Positioned(top: 20, right: 20, child: _buildCorner(1)),
        Positioned(bottom: 20, left: 20, child: _buildCorner(2)),
        Positioned(bottom: 20, right: 20, child: _buildCorner(3)),
      ],
    );
  }

  Widget _buildCorner(int type) {
    const double size = 30;
    const double thickness = 4;
    const Color color = Color(0xFF1565C0);
    
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          if (type == 0 || type == 2) Positioned(left: 0, top: 0, bottom: 0, child: Container(width: thickness, color: color)),
          if (type == 1 || type == 3) Positioned(right: 0, top: 0, bottom: 0, child: Container(width: thickness, color: color)),
          if (type == 0 || type == 1) Positioned(left: 0, right: 0, top: 0, child: Container(height: thickness, color: color)),
          if (type == 2 || type == 3) Positioned(left: 0, right: 0, bottom: 0, child: Container(height: thickness, color: color)),
        ],
      ),
    );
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

  Widget _buildCameraControls(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildControlBtn(
            icon: _cameraService.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            label: _cameraService.isPaused ? 'Resume' : 'Pause',
            onPressed: _handleTogglePause,
            isDark: isDark,
          ),
          _buildMainCaptureBtn(isDark),
          _buildControlBtn(
            icon: Icons.delete_outline_rounded,
            label: 'Clear All',
            onPressed: () => setState(() => _recognizedWords.clear()),
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildControlBtn({required IconData icon, required String label, required VoidCallback onPressed, required bool isDark}) {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: isDark ? Colors.white10 : Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 4)),
            ],
          ),
          child: IconButton(
            icon: Icon(icon, color: isDark ? AppTheme.accentBlue : const Color(0xFF1565C0), size: 28),
            onPressed: onPressed,
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? Colors.white70 : Colors.black54)),
      ],
    );
  }

  Widget _buildMainCaptureBtn(bool isDark) {
    return Consumer<TimerController>(
      builder: (context, timerController, child) {
        final isCountingDown = timerController.isCountingDown;
        return Column(
          children: [
            GestureDetector(
              onTap: isCountingDown ? null : _handleCapture,
              child: Opacity(
                opacity: isCountingDown ? 0.5 : 1.0,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF1565C0), width: 5),
                    boxShadow: [
                      BoxShadow(color: const Color(0xFF1565C0).withOpacity(0.2), blurRadius: 15, spreadRadius: 2),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: const BoxDecoration(
                        color: Color(0xFF1565C0),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Capture Sign', 
              style: TextStyle(
                fontSize: 14, 
                fontWeight: FontWeight.bold, 
                color: isDark ? Colors.white : const Color(0xFF1565C0)
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRecognizedWordsCard(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, spreadRadius: 5),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recognized Words',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tap a word to remove • Scroll to view all',
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),
          const SizedBox(height: 20),
          
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: [
              ..._recognizedWords.map((word) => _buildWordChip(word, isDark)),
              _buildAddMoreChip(isDark),
            ],
          ),
          
          const SizedBox(height: 24),
          
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.edit_note_rounded, size: 20),
                  label: const Text('Add Manually'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    side: const BorderSide(color: Color(0xFF1565C0)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWordChip(String word, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF1565C0).withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(word, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => setState(() => _recognizedWords.remove(word)),
            child: const Icon(Icons.close_rounded, size: 14, color: Color(0xFF1565C0)),
          ),
        ],
      ),
    );
  }

  Widget _buildAddMoreChip(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1565C0).withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.add_rounded, size: 16, color: Color(0xFF1565C0)),
          SizedBox(width: 4),
          Text('Add more', style: TextStyle(color: Color(0xFF1565C0), fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildAISentenceCard(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, spreadRadius: 5),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  '',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, height: 1.4),
                ),
              ),
              const SizedBox(width: 15),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1565C0).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.volume_up_rounded, color: Color(0xFF1565C0)),
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
