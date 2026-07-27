import 'package:flutter/material.dart';

import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/camera_side_control.dart';
import 'home_screen.dart';

class CameraTranslatorScreen extends StatelessWidget {
  const CameraTranslatorScreen({super.key});

  static const _primaryBlue = Color(0xFF2B6BFF);
  static const _headerGradientStart = Color(0xFF2B4FD9);
  static const _headerGradientEnd = Color(0xFF3B6BFF);
  static const _cameraBackground = Color(0xFFD4D8E3);
  static const _detectedSignBackground = Color(0xFFE8EEFF);
  static const _subtitleBlue = Color(0xFFB8CCFF);

  void _handleNavTap(BuildContext context, AppNavItem item) {
    switch (item) {
      case AppNavItem.home:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      case AppNavItem.camera:
        break;
      case AppNavItem.fsl:
      case AppNavItem.settings:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: Colors.white),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Camera Translator',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              'Live Sign Recognition',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: _subtitleBlue,
              ),
            ),
          ],
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [_headerGradientStart, _headerGradientEnd],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildCameraPreview(),
                  const SizedBox(height: 16),
                  _buildDetectedSignCard(),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _buildSpeakButton(),
                  ),
                  const SizedBox(height: 24),
                  Center(child: _buildCaptureButton()),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNavBar(
        currentItem: AppNavItem.camera,
        onItemSelected: (item) => _handleNavTap(context, item),
      ),
    );
  }

  Widget _buildCameraPreview() {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: _cameraBackground),
            Positioned(
              top: 14,
              left: 14,
              child: _buildStatusBadge(),
            ),
            Positioned(
              right: 14,
              top: 0,
              bottom: 0,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CameraSideControl(
                      label: 'Flash',
                      iconAsset: 'assets/images/flash.png',
                      onPressed: () {},
                    ),
                    const SizedBox(height: 18),
                    CameraSideControl(
                      label: 'Flip',
                      iconAsset: 'assets/images/flip.png',
                      onPressed: () {},
                    ),
                    const SizedBox(height: 18),
                    CameraSideControl(
                      label: 'Pause',
                      onPressed: () {},
                      icon: const Icon(
                        Icons.pause_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'No Hand detected',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetectedSignCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      decoration: BoxDecoration(
        color: _detectedSignBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Detected Sign',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _primaryBlue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '...',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: _primaryBlue,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpeakButton() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: _primaryBlue, width: 3),
          ),
          padding: const EdgeInsets.all(14),
          child: Image.asset(
            'assets/images/speak.png',
            fit: BoxFit.contain,
            color: _primaryBlue,
            colorBlendMode: BlendMode.srcIn,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Speak',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _primaryBlue,
          ),
        ),
      ],
    );
  }

  Widget _buildCaptureButton() {
    return Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _primaryBlue, width: 5),
        color: Colors.white,
      ),
      padding: const EdgeInsets.all(18),
      child: Image.asset(
        'assets/images/cam.png',
        fit: BoxFit.contain,
      ),
    );
  }
}
