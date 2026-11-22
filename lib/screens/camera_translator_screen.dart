import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:salinkamay/widgets/custom_bottom_nav.dart';
import 'package:salinkamay/widgets/face_overlay.dart';
import 'package:salinkamay/widgets/hand_overlay.dart';
import 'package:salinkamay/widgets/signs_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Tuning values
const int HOLD_FRAME_THRESHOLD = 12; // frames a sign must be held to be added
const double MIN_CONFIDENCE = 0.80; // ignore predictions below this
const double TTS_SPEECH_RATE = 0.4; // flutter_tts: 0.5 is normal speed
const int MOTION_REPLACE_WINDOW_MS = 2000;
const int MOTION_DISPLAY_MS = 1000;
const int signCooldownMs = 1000;

const ambiguousGroups = [
  ['V', '2'],
];

const Map<String, String> displayNames = {
  'TAPOSNA': 'TAPOS NA',
  'INGATKA': 'INGAT KA',
};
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
  static const _predictionChannel = EventChannel(
    'com.example.salinkamay/sign_predictions',
  );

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
  bool _isAmbiguousPopupOpen = false;
  DateTime? _signCooldownUntil;
  String? _lastConfirmedSign;
  bool _hasLostOrChangedSignSinceConfirm = true;

  // CLIP Notification state
  Timer? _clipToastTimer;
  late final AnimationController _clipToastFadeController;
  List<TextSpan>? _clipToastSpans;
  bool _clipToastIsAccepted = false;
  bool _clipToastIsModeToast = false;

  // Detection Mode state
  String _detectMode = 'both'; // 'both', 'static', 'motion'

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
    _clipToastFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _initTts();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString('detect_mode') ?? 'both';
      await _setDetectMode(savedMode, saveToPrefs: false, showToast: false);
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
      for (final exp in [
        "Questioning",
        "Negative",
        "Neutral",
        "Happy",
        "None",
      ]) {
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
        'Tagalog voice not installed. Install it in Settings > Language > Text-to-speech.',
      );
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
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // -------------------------------------------------------- Predictions

  void _startListeningToPredictions() {
    _predictionSubscription?.cancel();
    _predictionSubscription = _predictionChannel
        .receiveBroadcastStream()
        .listen((event) {
          if (event is Map) {
            final motion = event['motion'] as String?;
            if (motion != null && motion.isNotEmpty) {
              if (_signCooldownUntil != null &&
                  DateTime.now().isBefore(_signCooldownUntil!)) {
                return;
              }
              final motionConfidence = (event['confidence'] as num?)
                  ?.toDouble();
              _handleMotionLetter(motion, motionConfidence);
              _showClipNotification(
                isAccepted: true,
                label: motion,
                confidence: motionConfidence,
              );
              return;
            }

            final clipIgnored = event['clip_ignored'] as String?;
            if (clipIgnored != null && clipIgnored.isNotEmpty) {
              final reason = event['reason'] as String?;
              final confidence = (event['confidence'] as num?)?.toDouble();
              _showClipNotification(
                isAccepted: false,
                label: clipIgnored,
                reason: reason,
                confidence: confidence,
              );
              return;
            }

            final rawLetter = event['letter'] as String?;
            final rawConfidence = (event['confidence'] as num?)?.toDouble();
            final rawDetected =
                event['detected'] as bool? ??
                (rawLetter != null && rawLetter != '-');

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
            final hasFace =
                _showFace &&
                showSkeleton &&
                facePoints.isNotEmpty &&
                expression != "None";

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

  void _addAmbiguousChoice(String chosenLabel) {
    setState(() {
      if (_isWordSign(chosenLabel)) {
        if (_recognizedWords.isNotEmpty && _recognizedWords.last != ' ') {
          _recognizedWords.add(' ');
        }
        _recognizedWords.add(chosenLabel + _faceExpression);
        _recognizedWords.add(' ');
      } else {
        _recognizedWords.add(chosenLabel + _faceExpression);
      }
      _autoChipTimes.add(DateTime.now());
      if (_autoChipTimes.length > 5) {
        _autoChipTimes.removeAt(0);
      }
      _signCooldownUntil = DateTime.now().add(
        const Duration(milliseconds: signCooldownMs),
      );
      _lastConfirmedSign = chosenLabel;
      _hasLostOrChangedSignSinceConfirm = false;
      _showClipNotification(
        isAccepted: true,
        label: chosenLabel,
        confidence: _detectedConfidence,
      );
      _resetHoldLock();
    });
  }

  void _showAmbiguousPopup(List<String> group) {
    _isAmbiguousPopupOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: const Color(0xFF1E293B),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Select Sign',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 16,
                    runSpacing: 16,
                    children: group.map((lbl) {
                      return ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2B6BFF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                          _isAmbiguousPopupOpen = false;
                          _addAmbiguousChoice(lbl);
                        },
                        child: Text(
                          displayLabel(lbl),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _handlePrediction(String? letter, double? confidence) {
    if (_isAmbiguousPopupOpen) return;
    if (_detectMode == 'motion') {
      final holding =
          _motionHoldUntil != null && DateTime.now().isBefore(_motionHoldUntil!);
      if (!holding && mounted) {
        setState(() {
          _detectedLetter = null;
          _detectedConfidence = null;
        });
      }
      _resetHoldLock();
      return;
    }

    final valid =
        letter != null &&
        letter.isNotEmpty &&
        confidence != null &&
        confidence >= MIN_CONFIDENCE;

    if (!mounted) return;

    final isStaticMode = _detectMode == 'static';
    final holding = !isStaticMode &&
        _motionHoldUntil != null &&
        DateTime.now().isBefore(_motionHoldUntil!);
    final inCooldown = !isStaticMode &&
        _signCooldownUntil != null &&
        DateTime.now().isBefore(_signCooldownUntil!);

    setState(() {
      if (!valid) {
        if (!holding) {
          _detectedLetter = null;
          _detectedConfidence = null;
        }
        _hasLostOrChangedSignSinceConfirm = true;
        _resetHoldLock();
        return;
      }

      if (letter != _lastConfirmedSign) {
        _hasLostOrChangedSignSinceConfirm = true;
      }

      if (inCooldown) {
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
        if (letter == _lastConfirmedSign &&
            !_hasLostOrChangedSignSinceConfirm) {
          return;
        }

        List<String>? group;
        for (final g in ambiguousGroups) {
          if (g.contains(letter)) {
            group = g;
            break;
          }
        }

        if (group != null) {
          _hasConfirmedCurrent = true;
          _showAmbiguousPopup(group);
        } else {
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
          _signCooldownUntil = DateTime.now().add(
            const Duration(milliseconds: signCooldownMs),
          );
          _lastConfirmedSign = letter;
          _hasLostOrChangedSignSinceConfirm = false;
          _showClipNotification(
            isAccepted: true,
            label: letter,
            confidence: confidence,
          );
          _resetHoldLock();
        }
      }
    });
  }

  void _handleMotionLetter(String m, double? confidence) {
    if (_detectMode == 'static') return;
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
        .where(
          (t) => now.difference(t).inMilliseconds <= MOTION_REPLACE_WINDOW_MS,
        )
        .length;

    setState(() {
      int removed = 0;
      while (_recognizedWords.isNotEmpty && removed < recentChipsCount) {
        final lastToken = _recognizedWords.last;
        String baseText = lastToken;
        for (final exp in [
          "Questioning",
          "Negative",
          "Neutral",
          "Happy",
          "None",
        ]) {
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
      _motionHoldUntil = DateTime.now().add(
        const Duration(milliseconds: MOTION_DISPLAY_MS),
      );
      _signCooldownUntil = DateTime.now().add(
        const Duration(milliseconds: signCooldownMs),
      );
      _lastConfirmedSign = letterToAdd;
      _hasLostOrChangedSignSinceConfirm = false;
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
    final RenderBox overlay =
        Overlay.of(btnContext).context.findRenderObject() as RenderBox;
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(
          button.size.bottomRight(Offset.zero),
          ancestor: overlay,
        ),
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
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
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
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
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
    _clipToastTimer?.cancel();
    _clipToastFadeController.dispose();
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
        data: ThemeData.dark().copyWith(scaffoldBackgroundColor: bgColor),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 10,
                ),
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
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/home',
                (route) => false,
              );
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
                      child: Center(child: _buildControlButtonsColumn()),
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

  // ------------------------------------------------------ CLIP Notifications

  List<TextSpan>? _buildClipToastSpans({
    required bool isAccepted,
    required String label,
    String? reason,
    double? confidence,
  }) {
    final cleanLabel = displayLabel(label);
    final confPercent = confidence != null ? (confidence * 100).toInt() : 0;

    if (isAccepted) {
      return [
        const TextSpan(text: "Detected: "),
        TextSpan(
          text: cleanLabel,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        TextSpan(text: " ($confPercent%)"),
      ];
    }

    final lowerReason = (reason ?? '').toLowerCase();

    if (lowerReason.contains("low conf") ||
        lowerReason.contains("low confidence")) {
      return [
        const TextSpan(text: "Not sure: "),
        TextSpan(
          text: cleanLabel,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        TextSpan(text: " ($confPercent%). Try again, signing slowly."),
      ];
    } else if (lowerReason.contains("too short")) {
      return [const TextSpan(text: "Sign too short. Sign it a little slower.")];
    } else if (lowerReason.contains("too slow") ||
        lowerReason.contains("insufficient wrist travel") ||
        lowerReason.contains("too still") ||
        lowerReason.contains("movement") ||
        lowerReason.contains("travel")) {
      return [
        const TextSpan(text: "Not enough movement. Move your hand more."),
      ];
    } else if (lowerReason.contains("start mismatch") ||
        lowerReason.contains("start") ||
        lowerReason.contains("hand shape")) {
      return [
        const TextSpan(text: "Wrong start hand shape for "),
        TextSpan(
          text: cleanLabel,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const TextSpan(text: "."),
      ];
    } else {
      return [
        const TextSpan(text: "Not sure: "),
        TextSpan(
          text: cleanLabel,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const TextSpan(text: ". Try again, signing slowly."),
      ];
    }
  }

  void _showClipNotification({
    required bool isAccepted,
    required String label,
    String? reason,
    double? confidence,
  }) {
    if (!mounted) return;

    if (!isAccepted) {
      if (_signCooldownUntil != null &&
          DateTime.now().isBefore(_signCooldownUntil!)) {
        return;
      }
      if (reason?.toLowerCase().contains("cooldown") == true) {
        return;
      }
    }

    final spans = _buildClipToastSpans(
      isAccepted: isAccepted,
      label: label,
      reason: reason,
      confidence: confidence,
    );
    if (spans == null) return;

    _clipToastTimer?.cancel();

    setState(() {
      _clipToastSpans = spans;
      _clipToastIsAccepted = isAccepted;
      _clipToastIsModeToast = false;
    });

    _clipToastFadeController.forward(from: 0.0);

    _clipToastTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        _clipToastFadeController.reverse();
      }
    });
  }

  Widget _buildClipToastWidget() {
    if (_clipToastSpans == null) return const SizedBox.shrink();

    final bgColor = _clipToastIsModeToast
        ? const Color(0xFF2563EB)
        : _clipToastIsAccepted
            ? const Color(0xFF16A34A)
            : const Color(0xFFEA580C);

    final icon = _clipToastIsModeToast
        ? Icons.tune_rounded
        : _clipToastIsAccepted
            ? Icons.check_circle_rounded
            : Icons.warning_amber_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.3,
                ),
                children: _clipToastSpans,
              ),
            ),
          ),
        ],
      ),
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
                    painter: FaceOverlayPainter(
                      showSkeleton: showSkeleton && _showFace,
                      facePoints: _landmarkFace,
                      expression: _faceExpression,
                      fadeOpacity: _faceFadeController.value,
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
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

            // CLIP Notification Toast Overlay
            if (_isCameraEnabled && _clipToastSpans != null)
              Positioned(
                top: 52,
                left: 12,
                right: 90,
                child: FadeTransition(
                  opacity: _clipToastFadeController,
                  child: _buildClipToastWidget(),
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

  void _cycleDetectMode() {
    String nextMode = 'both';
    if (_detectMode == 'both') {
      nextMode = 'static';
    } else if (_detectMode == 'static') {
      nextMode = 'motion';
    } else {
      nextMode = 'both';
    }
    _setDetectMode(nextMode);
  }

  Future<void> _setDetectMode(
    String mode, {
    bool saveToPrefs = true,
    bool showToast = true,
  }) async {
    if (_isAmbiguousPopupOpen && mounted) {
      try {
        Navigator.of(context, rootNavigator: true).pop();
      } catch (_) {}
      _isAmbiguousPopupOpen = false;
    }

    setState(() {
      _detectMode = mode;
      _resetHoldLock();
      _detectedLetter = null;
      _detectedConfidence = null;
    });

    if (saveToPrefs) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('detect_mode', mode);
      } catch (_) {}
    }

    try {
      await _nativeChannel.invokeMethod('setDetectMode', {'mode': mode});
    } catch (e) {
      debugPrint("Failed to set detect mode: $e");
    }

    if (showToast) {
      _showModeToast(mode);
    }
  }

  void _showModeToast(String mode) {
    _clipToastTimer?.cancel();

    String enLine = '';
    String tlLine = '';

    if (mode == 'both') {
      enLine = 'Mode: Static + Motion';
      tlLine = 'Static at Motion: nakikilala ang hand shape at mga sign na may galaw';
    } else if (mode == 'static') {
      enLine = 'Mode: Static only';
      tlLine = 'Static lang: hand shape lang ang nakikilala';
    } else {
      enLine = 'Mode: Motion only';
      tlLine = 'Motion lang: mga sign na may galaw lang ang nakikilala';
    }

    final spans = <TextSpan>[
      TextSpan(
        text: '$enLine\n',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.white,
          fontSize: 14,
        ),
      ),
      TextSpan(
        text: tlLine,
        style: TextStyle(
          color: Colors.white.withOpacity(0.85),
          fontSize: 12,
        ),
      ),
    ];

    setState(() {
      _clipToastSpans = spans;
      _clipToastIsModeToast = true;
      _clipToastIsAccepted = true;
    });

    _clipToastFadeController.forward(from: 0.0);

    _clipToastTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        _clipToastFadeController.reverse();
      }
    });
  }

  void _showDetectModeSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'Detection Mode / Paraan ng Pagkilala',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildModeTile(
                sheetContext: sheetContext,
                mode: 'both',
                title: 'Static + Motion / Static at Motion',
                description:
                    'Detects hand shapes and moving signs / Nakikilala ang hand shape at mga sign na may galaw',
              ),
              _buildModeTile(
                sheetContext: sheetContext,
                mode: 'static',
                title: 'Static only / Static lang',
                description:
                    'Detects hand shapes only / Hand shape lang ang nakikilala',
              ),
              _buildModeTile(
                sheetContext: sheetContext,
                mode: 'motion',
                title: 'Motion only / Motion lang',
                description:
                    'Detects moving signs only / Mga sign na may galaw lang ang nakikilala',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildModeTile({
    required BuildContext sheetContext,
    required String mode,
    required String title,
    required String description,
  }) {
    final isSelected = _detectMode == mode;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      title: Text(
        title,
        style: TextStyle(
          color: isSelected ? const Color(0xFF3B82F6) : Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          description,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 12,
          ),
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_circle_rounded, color: Color(0xFF3B82F6))
          : const Icon(Icons.radio_button_unchecked_rounded,
              color: Colors.white38),
      onTap: () {
        Navigator.pop(sheetContext);
        _setDetectMode(mode);
      },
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
        const SizedBox(height: 12),
        _buildControlButton(
          child: Text(
            _detectMode == 'both'
                ? 'S/M'
                : _detectMode == 'static'
                    ? 'S'
                    : 'M',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          isActive: true,
          enabled: _isCameraEnabled,
          onTap: _cycleDetectMode,
          onLongPress: _showDetectModeSheet,
        ),
      ],
    );
  }

  Widget _buildControlButton({
    IconData? icon,
    Widget? child,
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
          color: isActive && enabled
              ? const Color(0xFF2B6BFF)
              : const Color(0x66000000),
        ),
        child: Center(
          child: child ??
              Icon(
                icon,
                color: enabled ? Colors.white : Colors.white38,
                size: 20,
              ),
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
            decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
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
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 20,
            ),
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
            icon: const Icon(
              Icons.info_outline_rounded,
              color: Colors.white,
              size: 22,
            ),
            onPressed: () => _showSignsSheet(context),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------ Signs sheet

  Future<void> _showSignsSheet(BuildContext context) async {
    // Record first-seen times for all known labels (runs on first open)
    final prefs = await SharedPreferences.getInstance();
    final allLabels = await _loadAllLabels();
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final label in allLabels) {
      final key = 'label_first_seen_$label';
      if (!prefs.containsKey(key)) {
        await prefs.setInt(key, now);
      }
    }
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SignsSheet(labels: allLabels, prefs: prefs),
    );
  }

  static Future<List<String>> _loadAllLabels() async {
    try {
      final dynamic res = await _nativeChannel.invokeMethod('getAllLabels');
      if (res is List) {
        final labels = res
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (labels.isNotEmpty) return labels;
      }
    } catch (e) {
      debugPrint("Error calling getAllLabels: $e");
    }
    final results = <String>{};
    for (final path in ['assets/labels.txt', 'assets/clip_labels.txt']) {
      try {
        final raw = await rootBundle.loadString(path);
        for (final line in raw.split('\n')) {
          final trimmed = line.trim();
          if (trimmed.isNotEmpty) results.add(trimmed);
        }
      } catch (_) {}
    }
    final sorted = results.toList()..sort();
    return sorted;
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
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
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
                    icon: Icon(
                      _isSpeaking ? Icons.stop : Icons.volume_up,
                      size: 20,
                    ),
                    label: Text(_isSpeaking ? 'Stop' : 'Speak'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      backgroundColor: const Color(0xFF2B6BFF),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.white12,
                      disabledForegroundColor: Colors.white38,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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
            Builder(
              builder: (context) {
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
                    for (final exp in [
                      "Questioning",
                      "Negative",
                      "Neutral",
                      "Happy",
                      "None",
                    ]) {
                      if (token.endsWith(exp)) {
                        expression = exp;
                        displayText = token.substring(
                          0,
                          token.length - exp.length,
                        );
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

                    final isLastQuestion =
                        (index == lastNonSpaceIndex) &&
                        expression == "Questioning";
                    final formattedText = displayLabel(displayText);
                    final textToShow = isLastQuestion
                        ? '$formattedText?'
                        : formattedText;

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
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      backgroundColor: isSpace
                          ? const Color(0xFF475569)
                          : const Color(0xFF2B6BFF),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      deleteIcon: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 16,
                      ),
                      onDeleted: () {
                        setState(() {
                          _recognizedWords.removeAt(index);
                          _resetHoldLock();
                        });
                      },
                    );
                  }),
                );
              },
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
