import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/widgets/app_header.dart';
import 'package:salinkamay/widgets/custom_bottom_nav.dart';
import 'package:salinkamay/widgets/signs_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TextToFslScreen extends StatefulWidget {
  const TextToFslScreen({super.key});

  @override
  State<TextToFslScreen> createState() => _TextToFslScreenState();
}

class _TextToFslScreenState extends State<TextToFslScreen> {
  final TextEditingController _textController = TextEditingController();

  VideoPlayerController? _videoPlayerController;
  int _sequenceId = 0;
  String? _lastPlayedText;

  final List<double> _speeds = [1.0, 1.25, 1.5, 2.0, 0.5];
  int _speedIndex = 0;
  double get _currentSpeed => _speeds[_speedIndex];

  final Map<String, bool> _assetExistenceCache = {};

  String get _speedLabel {
    final speed = _currentSpeed;
    if (speed == speed.roundToDouble()) {
      return '${speed.toStringAsFixed(1)}x';
    }
    return '${speed}x';
  }

  @override
  void dispose() {
    _sequenceId++;
    _videoPlayerController?.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<bool> _assetExists(String assetPath) async {
    if (_assetExistenceCache.containsKey(assetPath)) {
      return _assetExistenceCache[assetPath]!;
    }
    try {
      await rootBundle.load(assetPath);
      _assetExistenceCache[assetPath] = true;
      return true;
    } catch (_) {
      _assetExistenceCache[assetPath] = false;
      return false;
    }
  }

  Future<String?> _getValidAssetPath(String char) async {
    if (char.trim().isEmpty) return null;

    final upper = 'assets/videos/${char.toUpperCase()}.mp4';
    if (await _assetExists(upper)) return upper;

    final lower = 'assets/videos/${char.toLowerCase()}.mp4';
    if (await _assetExists(lower)) return lower;

    return null;
  }

  Future<void> _playSequence(String text) async {
    if (text.trim().isEmpty) return;

    _lastPlayedText = text;
    final currentSeqId = ++_sequenceId;

    final words = text.replaceAll('’', "'").trim().split(RegExp(r'\s+'));
    final List<String> validAssetPaths = [];

    for (int i = 0; i < words.length; i++) {
      // Whole-word signs (e.g. "ISANG MILYON", "SAMPU") before fingerspelling.
      if (i + 1 < words.length) {
        final phrase = await _getValidAssetPath('${words[i]} ${words[i + 1]}');
        if (phrase != null) {
          validAssetPaths.add(phrase);
          i++;
          continue;
        }
      }
      if (words[i].length > 1) {
        final word = await _getValidAssetPath(words[i]);
        if (word != null) {
          validAssetPaths.add(word);
          continue;
        }
      }
      for (final char in words[i].split('')) {
        final path = await _getValidAssetPath(char);
        if (path != null) {
          validAssetPaths.add(path);
        }
      }
    }

    if (validAssetPaths.isEmpty) {
      if (_videoPlayerController != null) {
        final oldController = _videoPlayerController;
        _videoPlayerController = null;
        if (mounted && currentSeqId == _sequenceId) {
          setState(() {});
        }
        await oldController?.dispose();
      }
      return;
    }

    for (int i = 0; i < validAssetPaths.length; i++) {
      if (!mounted || currentSeqId != _sequenceId) break;

      final assetPath = validAssetPaths[i];
      VideoPlayerController? nextController;

      try {
        nextController = VideoPlayerController.asset(assetPath);
        await nextController.initialize();
        await nextController.setPlaybackSpeed(_currentSpeed);
      } catch (e) {
        nextController?.dispose();
        continue;
      }

      if (!mounted || currentSeqId != _sequenceId) {
        nextController.dispose();
        break;
      }

      final oldController = _videoPlayerController;
      _videoPlayerController = nextController;

      if (mounted) {
        setState(() {});
      }

      await oldController?.dispose();

      final completer = Completer<void>();
      void listener() {
        if (!mounted || currentSeqId != _sequenceId) {
          if (!completer.isCompleted) completer.complete();
          return;
        }
        final value = nextController?.value;
        if (value != null && value.isInitialized) {
          final isAtEnd = value.position >= value.duration ||
              (value.duration > Duration.zero &&
                  (value.duration - value.position).inMilliseconds <= 100);
          if ((!value.isPlaying || value.isCompleted) &&
              isAtEnd &&
              value.position > Duration.zero) {
            if (!completer.isCompleted) completer.complete();
          }
        }
      }

      nextController.addListener(listener);
      await nextController.play();

      final videoDuration = nextController.value.duration;
      final timeoutDuration = (videoDuration.inMilliseconds > 0)
          ? Duration(
              milliseconds:
                  (videoDuration.inMilliseconds / _currentSpeed).round() + 1500)
          : const Duration(seconds: 5);

      await completer.future.timeout(
        timeoutDuration,
        onTimeout: () {
          if (!completer.isCompleted) completer.complete();
        },
      );

      nextController.removeListener(listener);

      if (currentSeqId != _sequenceId) {
        break;
      }
    }

    if (mounted && currentSeqId == _sequenceId) {
      final oldController = _videoPlayerController;
      _videoPlayerController = null;
      setState(() {});
      await oldController?.dispose();
    }
  }

  void _cyclePlaybackSpeed() {
    setState(() {
      _speedIndex = (_speedIndex + 1) % _speeds.length;
    });
    _videoPlayerController?.setPlaybackSpeed(_currentSpeed);
  }

  void _replaySequence() {
    final text = _textController.text.trim().isNotEmpty
        ? _textController.text
        : _lastPlayedText;
    if (text != null && text.trim().isNotEmpty) {
      _playSequence(text);
    }
  }

  static Future<List<String>> _loadVideoLabels() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final allAssets = manifest.listAssets();

      final videoFiles = allAssets.where((path) =>
        path.startsWith('assets/videos/') &&
        (path.endsWith('.mp4') || path.endsWith('.mov') || path.endsWith('.avi') || path.endsWith('.webm'))
      ).toList();

      final labels = <String>[];
      for (final path in videoFiles) {
        final filename = path.split('/').last;
        final dotIdx = filename.lastIndexOf('.');
        final name = (dotIdx != -1) ? filename.substring(0, dotIdx) : filename;
        if (name.isNotEmpty) {
          labels.add(name);
        }
      }
      return labels;
    } catch (e) {
      debugPrint("Error loading video asset manifest: $e");
      return [];
    }
  }

  Future<void> _showSignsSheet(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final videoLabels = await _loadVideoLabels();
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SignsSheet(
        labels: videoLabels,
        prefs: prefs,
        manifestOrderLabels: videoLabels,
      ),
    );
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
        actions: [
          IconButton(
            icon: const Icon(
              Icons.info_outline_rounded,
              color: Colors.white,
              size: 22,
            ),
            onPressed: () => _showSignsSheet(context),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          children: [
            // Full height avatar background / video player
            Positioned.fill(
              child: AvatarArea(
                controller: _videoPlayerController,
              ),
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
                    onPressed: _cyclePlaybackSpeed,
                    child: Text(
                      _speedLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildControlButton(
                    label: 'Replay animation',
                    onPressed: _replaySequence,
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
                      textInputAction: TextInputAction.done,
                      onSubmitted: (value) {
                        final textToPlay =
                            value.isNotEmpty ? value : _textController.text;
                        _playSequence(textToPlay);
                      },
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

/// Separate composable/widget for the avatar area, displaying centered avatar or video player
class AvatarArea extends StatelessWidget {
  final VideoPlayerController? controller;

  const AvatarArea({
    super.key,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      alignment: Alignment.center,
      child: (controller != null && controller!.value.isInitialized)
          ? AspectRatio(
              aspectRatio: controller!.value.aspectRatio,
              child: VideoPlayer(controller!),
            )
          : Image.asset(
              'assets/images/avatar.png',
              fit: BoxFit.contain,
            ),
    );
  }
}
