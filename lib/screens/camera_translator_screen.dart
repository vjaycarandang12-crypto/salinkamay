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
const int MOTION_REPLACE_WINDOW_MS = 2000;
const int MOTION_DISPLAY_MS = 1000;

const Map<String, String> displayNames = {'TAPOSNA': 'TAPOS NA'};
String displayLabel(String l) => displayNames[l] ?? l;

bool _isWordSign(String text) {
  final clean = text.trim();
  final upper = clean.toUpperCase();
  return clean.length > 1 && upper != 'J' && upper != 'Z' && upper != 'Ñ';
}

class CameraTranslatorScreen extends StatefulWidget {
  const CameraTranslatorScreen({super.key});

  @override
  State<CameraTranslatorScreen> createState() => _CameraTranslatorScreenState();
}

class _CameraTranslatorScreenState extends State<CameraTranslatorScreen>
    with TickerProviderStateMixin {
  static const _nativeChannel = MethodChannel('com.example.salinkamay/camera');
  static const _predictionChannel =
  EventChannel('com.example.salinkamay/sign_predictions');

  final GlobalKey _cameraBoxKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  bool _isNativeCameraActive = false;
  int? _textureId;

  late final AnimationController _faceFadeController;

  // Controls state
  bool _isHandDetected = false;
  List<List<Offset>> _landmarkHands = [];
  List<Offset> _landmarkFace = [];
  String _faceExpression = "None";
  bool _isFlashOn = false;
  bool showSkeleton = true;
  bool _showHand = true;
  bool _showFace = true;
  bool _isCameraEnabled = true;

  // Recognized chips (a letter, a word, or ' ' for a space)
  final List<String> _recognizedWords = [];

  // Live detection
  String? _detectedLetter;
  double? _detectedConfidence;
  StreamSubscription? _predictionSubscription;
  DateTime? _motionHoldUntil;

  // Hold-to-confirm state
  String? _trackingLetter;
  int _consecutiveFrames = 0;
  bool _hasConfirmedCurrent = false;
  final List<DateTime> _autoChipTimes = [];

  // Text-to-speech
  late final FlutterTts _tts;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _faceFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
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
      String text = chip;
      for (final exp in ["Questioning", "Negative", "Neutral", "Happy", "None"]) {
        if (text.endsWith(exp)) {
          text = text.substring(0, text.length - exp.length);
          break;
        }
      }
      text = displayLabel(text);
      if (text.trim().isEmpty) {
        flush();
      } else if (text.length == 1) {
        letters.write(text);
      } else {
        flush();
        words.add(text);
      }
    }
    flush();
    var result = words.join(' ');
    if (result.isNotEmpty) {
      final lastNonEmpty = chips.lastWhere(
        (c) => c.trim().isNotEmpty,
        orElse: () => '',
      );
      if (lastNonEmpty.endsWith("Questioning") && !result.endsWith('?')) {
        result = '$result?';
      }
    }
    return result;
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
            final motion = event['motion'] as String?;
            if (motion != null && motion.isNotEmpty) {
              final motionConfidence = (event['confidence'] as num?)?.toDouble();
              _handleMotionLetter(motion, motionConfidence);
              return;
            }

            final rawLetter = event['letter'] as String?;
            final rawConfidence = (event['confidence'] as num?)?.toDouble();
            final rawDetected = event['detected'] as bool? ?? (rawLetter != null && rawLetter != '-');

            final letter = _showHand ? rawLetter : null;
            final confidence = _showHand ? rawConfidence : null;
            final detected = _showHand ? rawDetected : false;

            List<List<Offset>> hands = [];
            if (_showHand && event['landmarks'] is List) {
              final landmarksList = event['landmarks'] as List;
              for (final hand in landmarksList) {
                if (hand is List) {
                  final pts = <Offset>[];
                  if (hand.isNotEmpty && hand.first is num) {
                    for (int i = 0; i < hand.length - 1; i += 2) {
                      final x = (hand[i] as num).toDouble();
                      final y = (hand[i + 1] as num).toDouble();
                      pts.add(Offset(x, y));
                    }
                  } else {
                    for (final pt in hand) {
                      if (pt is Map) {
                        final x = (pt['x'] as num?)?.toDouble() ?? 0.0;
                        final y = (pt['y'] as num?)?.toDouble() ?? 0.0;
                        pts.add(Offset(x, y));
                      }
                    }
                  }
                  if (pts.length == 21) {
                    hands.add(pts);
                  }
                }
              }
            }

            List<Offset> facePoints = [];
            String expression = "None";
            if (_showFace && showSkeleton) {
              if (event['face'] is List) {
                final faceList = event['face'] as List;
                if (faceList.isNotEmpty && faceList.first is num) {
                  for (int i = 0; i < faceList.length - 1; i += 2) {
                    final x = (faceList[i] as num).toDouble();
                    final y = (faceList[i + 1] as num).toDouble();
                    facePoints.add(Offset(x, y));
                  }
                } else {
                  for (final pt in faceList) {
                    if (pt is Map) {
                      final x = (pt['x'] as num?)?.toDouble() ?? 0.0;
                      final y = (pt['y'] as num?)?.toDouble() ?? 0.0;
                      facePoints.add(Offset(x, y));
                    }
                  }
                }
              }
              expression = event['expression'] as String? ?? "None";
            }
            final hasFace = _showFace && showSkeleton && facePoints.isNotEmpty && expression != "None";

            if (mounted) {
              final hadFace =
                  _landmarkFace.isNotEmpty && _faceExpression != "None";
              setState(() {
                _isHandDetected = detected;
                _landmarkHands = hands;
                _landmarkFace = facePoints;
                _faceExpression = expression;
              });

              if (hasFace) {
                if (_faceFadeController.status != AnimationStatus.forward &&
                    _faceFadeController.status != AnimationStatus.completed) {
                  _faceFadeController.forward();
                }
              } else {
                if (_faceFadeController.status != AnimationStatus.reverse &&
                    _faceFadeController.status != AnimationStatus.dismissed) {
                  _faceFadeController.reverse();
                }
              }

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
    final holding = _motionHoldUntil != null && DateTime.now().isBefore(_motionHoldUntil!);

    setState(() {
      if (!valid) {
        if (!holding) {
          _detectedLetter = null;
          _detectedConfidence = null;
        }
        _resetHoldLock();
        return;
      }

      if (!holding) {
        _detectedLetter = letter;
        _detectedConfidence = confidence;
      }

      if (letter != _trackingLetter) {
        _trackingLetter = letter;
        _consecutiveFrames = 1;
        _hasConfirmedCurrent = false;
      } else {
        _consecutiveFrames++;
      }

      if (_consecutiveFrames >= HOLD_FRAME_THRESHOLD && !_hasConfirmedCurrent) {
        if (_isWordSign(letter)) {
          if (_recognizedWords.isNotEmpty && _recognizedWords.last != ' ') {
            _recognizedWords.add(' ');
          }
          _recognizedWords.add(letter + _faceExpression);
          _recognizedWords.add(' ');
        } else {
          _recognizedWords.add(letter + _faceExpression);
        }
        _autoChipTimes.add(DateTime.now());
        if (_autoChipTimes.length > 5) {
          _autoChipTimes.removeAt(0);
        }
        _hasConfirmedCurrent = true;
      }
    });
  }

  void _handleMotionLetter(String m, double? confidence) {
    List<String> startLetters;
    final lowerM = m.toLowerCase();
    if (lowerM == 'j') {
      startLetters = ['I'];
    } else if (lowerM == 'z') {
      startLetters = ['V'];
    } else if (lowerM == 'ñ') {
      startLetters = ['N', 'U'];
    } else {
      startLetters = [];
    }

    final now = DateTime.now();
    final recentChipsCount = _autoChipTimes
        .where((t) => now.difference(t).inMilliseconds <= MOTION_REPLACE_WINDOW_MS)
        .length;

    setState(() {
      int removed = 0;
      while (_recognizedWords.isNotEmpty && removed < recentChipsCount) {
        final lastToken = _recognizedWords.last;
        String baseText = lastToken;
        for (final exp in ["Questioning", "Negative", "Neutral", "Happy", "None"]) {
          if (baseText.endsWith(exp)) {
            baseText = baseText.substring(0, baseText.length - exp.length);
            break;
          }
        }
        if (startLetters.contains(baseText.trim())) {
          _recognizedWords.removeLast();
          removed++;
        } else {
          break;
        }
      }

      _autoChipTimes.clear();
      final letterToAdd = (lowerM == 'ñ') ? 'Ñ' : m.toUpperCase();
      if (_isWordSign(letterToAdd)) {
        if (_recognizedWords.isNotEmpty && _recognizedWords.last != ' ') {
          _recognizedWords.add(' ');
        }
        _recognizedWords.add(letterToAdd + _faceExpression);
        _recognizedWords.add(' ');
      } else {
        _recognizedWords.add(letterToAdd + _faceExpression);
      }
      _detectedLetter = letterToAdd;
      _detectedConfidence = confidence;
      _motionHoldUntil = DateTime.now().add(const Duration(milliseconds: MOTION_DISPLAY_MS));
      _resetHoldLock();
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

  void _showEyeMenu(BuildContext btnContext) {
    final RenderBox button = btnContext.findRenderObject() as RenderBox;
    final RenderBox overlay = Overlay.of(btnContext).context.findRenderObject() as RenderBox;
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    showMenu(
      context: context,
      position: position,
      color: const Color(0xFF1E293B),
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      items: [
        PopupMenuItem<void>(
          enabled: false,
          child: StatefulBuilder(
            builder: (menuContext, setMenuState) {
              return SizedBox(
                width: 150,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Hand',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Switch(
                          value: _showHand,
                          activeColor: const Color(0xFF2B6BFF),
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          onChanged: (val) {
                            setState(() {
                              _showHand = val;
                              if (!_showHand) {
                                _isHandDetected = false;
                                _landmarkHands = [];
                                _detectedLetter = null;
                                _detectedConfidence = null;
                                _resetHoldLock();
                              }
                            });
                            setMenuState(() {});
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Face',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Switch(
                          value: _showFace,
                          activeColor: const Color(0xFF2B6BFF),
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          onChanged: (val) {
                            setState(() {
                              _showFace = val;
                              if (!_showFace) {
                                _landmarkFace = [];
                                _faceExpression = "None";
                              }
                            });
                            setMenuState(() {});
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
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
    _faceFadeController.dispose();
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
          body: OrientationBuilder(
            builder: (context, orientation) {
              if (orientation == Orientation.landscape) {
                return _buildLandscapeLayout(context);
              }
              return _buildPortraitLayout(context);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPortraitLayout(BuildContext context) {
    return Column(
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
                child: _buildCameraPreview(),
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
                child: _buildControlButtonsColumn(),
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
    );
  }

  Widget _buildLandscapeLayout(BuildContext context) {
    return Row(
      children: [
        NavigationRail(
          selectedIndex: 1,
          backgroundColor: const Color(0xFF0D47A1),
          selectedIconTheme: const IconThemeData(color: Colors.white),
          unselectedIconTheme: const IconThemeData(color: Colors.white54),
          selectedLabelTextStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          unselectedLabelTextStyle: const TextStyle(
            color: Colors.white54,
            fontSize: 12,
          ),
          labelType: NavigationRailLabelType.all,
          onDestinationSelected: (index) {
            if (index == 1) return;
            String routeName = '/home';
            switch (index) {
              case 0:
                routeName = '/home';
                break;
              case 1:
                routeName = '/camera_translator';
                break;
              case 2:
                routeName = '/text_to_fsl';
                break;
              case 3:
                routeName = '/settings';
                break;
            }
            if (index == 0) {
              Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
            } else {
              Navigator.pushReplacementNamed(context, routeName);
            }
          },
          destinations: const [
            NavigationRailDestination(
              icon: Icon(Icons.home_filled),
              label: Text('Home'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.camera_alt),
              label: Text('Camera'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.forum_rounded),
              label: Text('FSL'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.settings),
              label: Text('Settings'),
            ),
          ],
        ),
        Expanded(
          child: Column(
            children: [
              _buildHeader(context, isCompact: true),
              Expanded(
                child: Row(
                  children: [
                    // 1. Camera preview 3:4 at full available height
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: _buildCameraPreview(),
                    ),

                    // 2. Expanded Column with Detected Sign card and Recognized Words card (chips wrap)
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Column(
                          children: [
                            _buildDetectedSignCard(),
                            _buildRecognizedWordsCard(),
                          ],
                        ),
                      ),
                    ),

                    // 3. Vertical column of flash/eye/power buttons on the right
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10.0),
                      child: Center(
                        child: _buildControlButtonsColumn(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCameraPreview() {
    return ClipRRect(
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
                  hands: _showHand ? _landmarkHands : [],
                  show: showSkeleton && _showHand,
                ),
              ),

            // Face Overlay
            if (_isCameraEnabled &&
                showSkeleton &&
                _showFace &&
                (_landmarkFace.isNotEmpty ||
                    _faceFadeController.isAnimating ||
                    _faceFadeController.value > 0.0) &&
                _faceExpression != "None")
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _FaceOverlayPainter(
                      showSkeleton: showSkeleton && _showFace,
                      facePoints: _landmarkFace,
                      expression: _faceExpression,
                      fadeOpacity: _faceFadeController.value,
                      repaint: _faceFadeController,
                    ),
                  ),
                ),
              ),

            // Status Badge (Top-Left)
            if (_isCameraEnabled)
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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

            // Expression Pills (Bottom-Right)
            if (_isCameraEnabled && showSkeleton && _showFace)
              Positioned(
                bottom: 12,
                right: 12,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildExpressionPill("Happy", Colors.green),
                    const SizedBox(height: 3),
                    _buildExpressionPill("Neutral", Colors.grey),
                    const SizedBox(height: 3),
                    _buildExpressionPill("Questioning", Colors.amber),
                    const SizedBox(height: 3),
                    _buildExpressionPill("Negative", Colors.red),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButtonsColumn() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildControlButton(
          icon: _isFlashOn ? Icons.flash_on : Icons.flash_off,
          isActive: _isFlashOn,
          enabled: _isCameraEnabled,
          onTap: _toggleFlash,
        ),
        const SizedBox(height: 12),
        Builder(
          builder: (btnContext) {
            return _buildControlButton(
              icon: showSkeleton ? Icons.visibility : Icons.visibility_off,
              isActive: showSkeleton,
              enabled: _isCameraEnabled,
              onTap: _toggleSkeleton,
              onLongPress: () => _showEyeMenu(btnContext),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildControlButton(
          icon: Icons.power_settings_new,
          isActive: _isCameraEnabled,
          enabled: true,
          onTap: _toggleCameraPower,
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required bool isActive,
    required bool enabled,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      onLongPress: enabled ? onLongPress : null,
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

  Widget _buildExpressionPill(String label, Color dotColor) {
    final isSelected =
        _faceExpression.trim().toLowerCase() == label.toLowerCase();
    return Container(
      width: 110,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0x992B6BFF) : const Color(0x80000000),
        borderRadius: BorderRadius.circular(12),
        border: isSelected
            ? Border.all(color: Colors.white38, width: 1.0)
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dotColor,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white70,
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, {bool isCompact = false}) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.only(
        top: isCompact ? (topPadding > 0 ? topPadding : 8) : topPadding + 10,
        left: 10,
        right: 10,
        bottom: isCompact ? 8 : 16,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
        ),
        borderRadius: isCompact
            ? const BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              )
            : const BorderRadius.only(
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
          if (isCompact)
            const Text(
              'Camera Translator',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            )
          else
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
                _detectedLetter != null ? displayLabel(_detectedLetter!) : '-',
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
            Builder(builder: (context) {
              int lastNonSpaceIndex = -1;
              for (int i = _recognizedWords.length - 1; i >= 0; i--) {
                if (_recognizedWords[i].trim().isNotEmpty) {
                  lastNonSpaceIndex = i;
                  break;
                }
              }

              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(_recognizedWords.length, (index) {
                  final token = _recognizedWords[index];
                  final isSpace = token == ' ';

                  String displayText = token;
                  String expression = "None";
                  for (final exp in ["Questioning", "Negative", "Neutral", "Happy", "None"]) {
                    if (token.endsWith(exp)) {
                      expression = exp;
                      displayText = token.substring(0, token.length - exp.length);
                      break;
                    }
                  }

                  Color? dotColor;
                  if (showSkeleton) {
                    if (expression == "Neutral") {
                      dotColor = Colors.grey;
                    } else if (expression == "Questioning") {
                      dotColor = Colors.amber;
                    } else if (expression == "Happy") {
                      dotColor = Colors.green;
                    } else if (expression == "Negative") {
                      dotColor = Colors.red;
                    }
                  }

                  final isLastQuestion = (index == lastNonSpaceIndex) && expression == "Questioning";
                  final formattedText = displayLabel(displayText);
                  final textToShow = isLastQuestion ? '$formattedText?' : formattedText;

                  return Chip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (dotColor != null) ...[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: dotColor,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          isSpace ? '\u2423' : textToShow,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],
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
              );
            }),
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

class _FaceOverlayPainter extends CustomPainter {
  final bool showSkeleton;
  final List<Offset> facePoints;
  final String expression;
  final double fadeOpacity;
  final bool mirror;

  _FaceOverlayPainter({
    required this.showSkeleton,
    required this.facePoints,
    required this.expression,
    required this.fadeOpacity,
    this.mirror = false,
    required Listenable repaint,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    if (!showSkeleton ||
        facePoints.isEmpty ||
        expression == "None" ||
        expression.isEmpty ||
        fadeOpacity <= 0.0) {
      return;
    }

    Offset p(Offset o) => Offset(
          (mirror ? 1.0 - o.dx : o.dx) * size.width,
          o.dy * size.height,
        );

    final mappedPoints = facePoints.map((pt) => p(pt)).toList();

    double minX = double.infinity;
    double maxX = double.negativeInfinity;
    double minY = double.infinity;
    double maxY = double.negativeInfinity;

    for (final pt in mappedPoints) {
      final px = pt.dx;
      final py = pt.dy;

      if (px < minX) minX = px;
      if (px > maxX) maxX = px;
      if (py < minY) minY = py;
      if (py > maxY) maxY = py;
    }

    if (!minX.isFinite || !maxX.isFinite || !minY.isFinite || !maxY.isFinite) {
      return;
    }

    // 1. Draw face dots
    final dotPaint = Paint()
      ..color = Colors.white.withOpacity(0.5)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    for (final pt in mappedPoints) {
      canvas.drawCircle(pt, 1.0, dotPaint);
    }

    // 2. Thin white box
    final boxPaint = Paint()
      ..color = Colors.white.withOpacity(fadeOpacity.clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    final rect = Rect.fromLTRB(minX, minY, maxX, maxY);
    canvas.drawRect(rect, boxPaint);

    // 3. Expression label tag at top-right
    final textPainter = TextPainter(
      text: TextSpan(
        text: expression,
        style: TextStyle(
          color: Colors.black.withOpacity(fadeOpacity.clamp(0.0, 1.0)),
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();

    const paddingH = 4.0;
    const paddingV = 2.0;
    final tagWidth = textPainter.width + (paddingH * 2);
    final tagHeight = textPainter.height + (paddingV * 2);

    double tagLeft = maxX - tagWidth;
    if (tagLeft < 0) tagLeft = 0;
    double tagTop = minY - tagHeight;
    if (tagTop < 0) tagTop = minY;

    final tagRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(tagLeft, tagTop, tagWidth, tagHeight),
      const Radius.circular(3.0),
    );

    final tagBgPaint = Paint()
      ..color = Colors.white.withOpacity(fadeOpacity.clamp(0.0, 1.0))
      ..style = PaintingStyle.fill;

    canvas.drawRRect(tagRect, tagBgPaint);
    textPainter.paint(
      canvas,
      Offset(tagLeft + paddingH, tagTop + paddingV),
    );
  }

  @override
  bool shouldRepaint(covariant _FaceOverlayPainter oldDelegate) {
    return oldDelegate.showSkeleton != showSkeleton ||
        oldDelegate.facePoints != facePoints ||
        oldDelegate.expression != expression ||
        oldDelegate.fadeOpacity != fadeOpacity ||
        oldDelegate.mirror != mirror;
  }
}
