import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:salinkamay/widgets/custom_bottom_nav.dart';
import 'package:salinkamay/widgets/hand_overlay.dart';

// Tuning values
const int HOLD_FRAME_THRESHOLD = 12; // frames a sign must be held to be added
const double MIN_CONFIDENCE = 0.80; // ignore predictions below this
const double TTS_SPEECH_RATE = 0.4; // flutter_tts: 0.5 is normal speed

class CameraTranslatorScreen extends StatefulWidget {
  const CameraTranslatorScreen({super.key});

  @override
  State<CameraTranslatorScreen> createState() => _CameraTranslatorScreenState();
}

class _CameraTranslatorScreenState extends State<CameraTranslatorScreen> {
  static const _nativeChannel = MethodChannel('com.example.salinkamay/camera');
  static const _predictionChannel =
  EventChannel('com.example.salinkamay/sign_predictions');

  final GlobalKey _cameraBoxKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  bool _isNativeCameraActive = false;
  int? _textureId;

  // Controls state
  bool _isHandDetected = false;
  List<List<Offset>> _landmarkHands = [];
  bool _isFlashOn = false;
  bool showSkeleton = true;
  bool _isCameraEnabled = true;

  // Recognized chips (a letter, a word, or ' ' for a space)
  final List<String> _recognizedWords = [];

  // Live detection
  String? _detectedLetter;
  double? _detectedConfidence;
  StreamSubscription? _predictionSubscription;

  // Hold-to-confirm state
  String? _trackingLetter;
  int _consecutiveFrames = 0;
  bool _hasConfirmedCurrent = false;

  // Text-to-speech
  late final FlutterTts _tts;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _initTts();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncNativeCamera().then((_) {
        if (_isNativeCameraActive) {
          _startListeningToPredictions();
        }
      });
    });
  }

  // ---------------------------------------------------------------- TTS

  void _initTts() {
    _tts = FlutterTts();
    _tts.setSpeechRate(TTS_SPEECH_RATE);
    _tts.setStartHandler(() {
      if (mounted) setState(() => _isSpeaking = true);
    });
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setErrorHandler((msg) {
      if (mounted) setState(() => _isSpeaking = false);
    });
  }

  Future<bool> _setupTagalog() async {
    for (final tag in ['fil-PH', 'fil_PH', 'fil', 'tl-PH', 'tl_PH', 'tl']) {
      try {
        final installed = await _tts.isLanguageInstalled(tag);
        if (installed == true || installed == 1) {
          await _tts.setLanguage(tag);
          return true;
        }
      } catch (_) {}
      try {
        final available = await _tts.isLanguageAvailable(tag);
        if (available == true || available == 1) {
          await _tts.setLanguage(tag);
          return true;
        }
      } catch (_) {}
    }
    return false;
  }

  String _buildSpeechText(List<String> chips) {
    final words = <String>[];
    final letters = StringBuffer();

    void flush() {
      if (letters.isNotEmpty) {
        words.add(letters.toString());
        letters.clear();
      }
    }

    for (final chip in chips) {
      if (chip.trim().isEmpty) {
        flush();
      } else if (chip.length == 1) {
        letters.write(chip);
      } else {
        flush();
        words.add(chip);
      }
    }
    flush();
    return words.join(' ');
  }

  Future<void> _speak() async {
    if (_recognizedWords.isEmpty) return;
    final ready = await _setupTagalog();
    if (!ready) {
      _showMessage(
          'Tagalog voice not installed. Install it in Settings > Language > Text-to-speech.');
      return;
    }
    await _tts.setSpeechRate(TTS_SPEECH_RATE);
    final text = _buildSpeechText(_recognizedWords);
    if (text.isEmpty) return;
    setState(() => _isSpeaking = true);
    await _tts.speak(text);
  }

  Future<void> _stopSpeaking() async {
    await _tts.stop();
    if (mounted) setState(() => _isSpeaking = false);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // -------------------------------------------------------- Predictions

  void _startListeningToPredictions() {
    _predictionSubscription?.cancel();
    _predictionSubscription =
        _predictionChannel.receiveBroadcastStream().listen((event) {
          if (event is Map) {
            final letter = event['letter'] as String?;
            final confidence = (event['confidence'] as num?)?.toDouble();
            final detected = event['detected'] as bool? ?? (letter != null && letter != '-');

            List<List<Offset>> hands = [];
            if (event['landmarks'] is List) {
              final landmarksList = event['landmarks'] as List;
              for (final hand in landmarksList) {
                if (hand is List) {
                  final pts = <Offset>[];
                  for (final pt in hand) {
                    if (pt is Map) {
                      final x = (pt['x'] as num?)?.toDouble() ?? 0.0;
                      final y = (pt['y'] as num?)?.toDouble() ?? 0.0;
                      pts.add(Offset(x, y));
                    }
                  }
                  hands.add(pts);
                }
              }
            }

            if (mounted) {
              setState(() {
                _isHandDetected = detected;
                _landmarkHands = hands;
              });
              _handlePrediction(letter, confidence);
            }
          }
        });
  }

  void _resetHoldLock() {
    _trackingLetter = null;
    _consecutiveFrames = 0;
    _hasConfirmedCurrent = false;
  }

  void _handlePrediction(String? letter, double? confidence) {
    final valid = letter != null &&
        letter.isNotEmpty &&
        confidence != null &&
        confidence >= MIN_CONFIDENCE;

    if (!mounted) return;
    setState(() {
      if (!valid) {
        _detectedLetter = null;
        _detectedConfidence = null;
        _resetHoldLock();
        return;
      }

      _detectedLetter = letter;
      _detectedConfidence = confidence;

      if (letter != _trackingLetter) {
        _trackingLetter = letter;
        _consecutiveFrames = 1;
        _hasConfirmedCurrent = false;
      } else {
        _consecutiveFrames++;
      }

      if (_consecutiveFrames >= HOLD_FRAME_THRESHOLD && !_hasConfirmedCurrent) {
        _recognizedWords.add(letter);
        _hasConfirmedCurrent = true;
      }
    });
  }

  // ------------------------------------------------------ Native camera controls

  Future<void> _toggleFlash() async {
    setState(() => _isFlashOn = !_isFlashOn);
    try {
      await _nativeChannel.invokeMethod('toggleFlash', {'enable': _isFlashOn});
    } catch (e) {
      debugPrint("Failed to toggle flash: $e");
    }
  }

  void _toggleSkeleton() {
    setState(() => showSkeleton = !showSkeleton);
    try {
      _nativeChannel.invokeMethod('toggleSkeleton');
    } catch (e) {
      debugPrint("Failed to toggle skeleton: $e");
    }
  }

  Future<void> _toggleCameraPower() async {
    setState(() => _isCameraEnabled = !_isCameraEnabled);
    try {
      await _nativeChannel.invokeMethod('toggleCameraActiveState');
    } catch (e) {
      debugPrint("Failed to toggle camera active state: $e");
    }
  }

  // ------------------------------------------------------ Chip actions

  void _addSpace() {
    setState(() {
      _recognizedWords.add(' ');
      _resetHoldLock();
    });
  }

  void _deleteLast() {
    if (_isSpeaking) _stopSpeaking();
    setState(() {
      _recognizedWords.removeLast();
      _resetHoldLock();
    });
  }

  void _clearAll() {
    HapticFeedback.mediumImpact();
    if (_isSpeaking) _stopSpeaking();
    setState(() {
      _recognizedWords.clear();
      _resetHoldLock();
    });
  }

  // ------------------------------------------------------ Native camera

  Future<void> _syncNativeCamera() async {
    try {
      final dynamic res = await _nativeChannel.invokeMethod('showCamera', {
        'mode': 'translate',
        'topOffset': 0.0,
        'leftOffset': 0.0,
        'cardWidth': 0.0,
        'cardHeight': 0.0,
      });
      if (mounted) {
        setState(() {
          if (res is int) _textureId = res;
          _isNativeCameraActive = true;
        });
        _startListeningToPredictions();
      }
    } on PlatformException catch (e) {
      debugPrint("Failed to sync native camera: '${e.message}'.");
    }
  }

  Future<void> _hideNativeCamera() async {
    try {
      await _nativeChannel.invokeMethod('hideCamera');
    } on PlatformException catch (e) {
      debugPrint("Failed to hide native camera: '${e.message}'.");
    }
  }

  @override
  void dispose() {
    _tts.stop();
    _scrollController.dispose();
    _predictionSubscription?.cancel();
    _hideNativeCamera();
    super.dispose();
  }

  // -------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFF0F172A);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Theme(
        data: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: bgColor,
        ),
        child: Scaffold(
          backgroundColor: bgColor,
          body: Column(
            children: [
              // 1. Fixed AppHeader at top
              _buildHeader(context),

              // 2. Main content area with camera fixed behind scrolling cards
              Expanded(
                child: Stack(
                  children: [
                    // (a) Fixed 3:4 Camera Preview with overlays
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                      child: ClipRRect(
                        key: _cameraBoxKey,
                        borderRadius: BorderRadius.circular(20),
                        child: AspectRatio(
                          aspectRatio: 3 / 4,
                          child: Stack(
                            children: [
                              // Camera Texture
                              if (_textureId != null && _isCameraEnabled)
                                Texture(textureId: _textureId!)
                              else
                                Container(color: Colors.black),

                              // Hand Overlay
                              if (_isCameraEnabled)
                                Positioned.fill(
                                  child: HandOverlay(
                                    hands: _landmarkHands,
                                    show: showSkeleton,
                                  ),
                                ),

                              // Status Badge (Top-Left)
                              if (_isCameraEnabled)
                                Positioned(
                                  top: 12,
                                  left: 12,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF2B6BFF),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: _isHandDetected ? Colors.green : Colors.red,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _isHandDetected ? "Hand detected" : "No Hand detected",
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // (b) SingleChildScrollView with transparent spacer, sliding UP OVER camera
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cameraWidth = constraints.maxWidth - 30;
                        final cameraHeight = cameraWidth * (4 / 3);

                        return SingleChildScrollView(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: Column(
                            children: [
                              // Transparent spacer matching fixed camera box height + vertical padding
                              IgnorePointer(
                                child: SizedBox(height: cameraHeight + 20),
                              ),

                              // Opaque dark cards sliding over camera
                              _buildDetectedSignCard(),
                              _buildRecognizedWordsCard(),
                              const SizedBox(height: 100), // bottom nav clearance
                            ],
                          ),
                        );
                      },
                    ),

                    // (c) Camera Control Buttons Column (Top-Right of Camera preview box)
                    Positioned(
                      top: 22,
                      right: 27,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildControlButton(
                            icon: _isFlashOn ? Icons.flash_on : Icons.flash_off,
                            isActive: _isFlashOn,
                            enabled: _isCameraEnabled,
                            onTap: _toggleFlash,
                          ),
                          const SizedBox(height: 12),
                          _buildControlButton(
                            icon: showSkeleton ? Icons.visibility : Icons.visibility_off,
                            isActive: showSkeleton,
                            enabled: _isCameraEnabled,
                            onTap: _toggleSkeleton,
                          ),
                          const SizedBox(height: 12),
                          _buildControlButton(
                            icon: Icons.power_settings_new,
                            isActive: _isCameraEnabled,
                            enabled: true,
                            onTap: _toggleCameraPower,
                          ),
                        ],
                      ),
                    ),

                    // (d) Fixed bottom navigation bar
                    const Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: CustomBottomNav(currentIndex: 1),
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

  Widget _buildControlButton({
    required IconData icon,
    required bool isActive,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isActive && enabled ? const Color(0xFF2B6BFF) : const Color(0x66000000),
        ),
        child: Icon(
          icon,
          color: enabled ? Colors.white : Colors.white38,
          size: 20,
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.only(top: topPadding + 10, left: 10, right: 10, bottom: 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text(
                'Camera Translator',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'FSL to Text/Voice',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.info_outline_rounded,
                color: Colors.white, size: 22),
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildDetectedSignCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Detected Sign',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(
                _detectedLetter ?? '-',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (_detectedConfidence != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF2B6BFF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${(_detectedConfidence! * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecognizedWordsCard() {
    final isEmpty = _recognizedWords.isEmpty;
    final lastIsSpace = !isEmpty && _recognizedWords.last == ' ';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Recognized Words',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 12),

          // Buttons: Speak | Space | Delete (hold to clear all)
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: isEmpty
                        ? null
                        : () => _isSpeaking ? _stopSpeaking() : _speak(),
                    icon: Icon(_isSpeaking ? Icons.stop : Icons.volume_up,
                        size: 20),
                    label: Text(_isSpeaking ? 'Stop' : 'Speak'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      backgroundColor: const Color(0xFF2B6BFF),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.white12,
                      disabledForegroundColor: Colors.white38,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: (isEmpty || lastIsSpace) ? null : _addSpace,
                    icon: const Icon(Icons.space_bar, size: 20),
                    label: const Text('Space'),
                    style: _outlinedStyle(disabled: isEmpty || lastIsSpace),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: isEmpty ? null : _deleteLast,
                    onLongPress: isEmpty ? null : _clearAll,
                    icon: const Icon(Icons.backspace_outlined, size: 20),
                    label: const Text('Delete'),
                    style: _outlinedStyle(disabled: isEmpty),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Chips wrap onto new lines; the card grows to show all of them
          if (isEmpty)
            Row(
              children: const [
                Icon(Icons.auto_awesome, color: Colors.white38, size: 18),
                SizedBox(width: 8),
                Text(
                  'No words recognized yet',
                  style: TextStyle(color: Colors.white38, fontSize: 15),
                ),
              ],
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(_recognizedWords.length, (index) {
                final token = _recognizedWords[index];
                final isSpace = token == ' ';
                return Chip(
                  label: Text(
                    isSpace ? '\u2423' : token,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  backgroundColor:
                  isSpace ? const Color(0xFF475569) : const Color(0xFF2B6BFF),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  deleteIcon:
                  const Icon(Icons.close, color: Colors.white, size: 16),
                  onDeleted: () {
                    setState(() {
                      _recognizedWords.removeAt(index);
                      _resetHoldLock();
                    });
                  },
                );
              }),
            ),
        ],
      ),
    );
  }

  ButtonStyle _outlinedStyle({required bool disabled}) {
    return OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      foregroundColor: Colors.white,
      disabledForegroundColor: Colors.white38,
      side: BorderSide(color: disabled ? Colors.white12 : Colors.white24),
      minimumSize: const Size(0, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
