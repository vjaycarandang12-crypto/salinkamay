import 'package:flutter/material.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/widgets/app_header.dart';
import 'package:salinkamay/widgets/custom_bottom_nav.dart';

class TextToFslScreen extends StatefulWidget {
  const TextToFslScreen({super.key});

  @override
  State<TextToFslScreen> createState() => _TextToFslScreenState();
}

class _TextToFslScreenState extends State<TextToFslScreen> {
  final TextEditingController _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      appBar: AppHeader(
        title: 'Text to FSL',
        subtitle: 'Filipino Sign Language',
        gradient: AppTheme.blueGradient,
        onBack: () {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            Navigator.pushReplacementNamed(context, '/home');
          }
        },
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          children: [
            // Full height avatar background
            const Positioned.fill(
              child: AvatarArea(),
            ),

            // Left side controls and "Type here" input floating over background
            Positioned(
              left: 16,
              right: 16,
              bottom: 12,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildControlButton(
                    label: 'Playback speed',
                    onPressed: () {},
                    child: const Text(
                      '1.0x',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildControlButton(
                    label: 'Replay animation',
                    onPressed: () {},
                    child: const Icon(
                      Icons.replay_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Text input field directly above bottom nav
                  Container(
                    height: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9D9D9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.black, width: 1.5),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    alignment: Alignment.centerLeft,
                    child: TextField(
                      controller: _textController,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 18,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Type here',
                        hintStyle: TextStyle(
                          color: Colors.black87,
                          fontSize: 18,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomNav(currentIndex: 2),
    );
  }

  Widget _buildControlButton({
    required String label,
    required Widget child,
    required VoidCallback onPressed,
  }) {
    return Semantics(
      label: label,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF16469D),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black, width: 1.5),
            ),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Separate composable/widget for the avatar area, displaying centered avatar
class AvatarArea extends StatelessWidget {
  const AvatarArea({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      alignment: Alignment.center,
      child: Image.asset(
        'assets/images/avatar.png',
        fit: BoxFit.contain,
      ),
    );
  }
}
