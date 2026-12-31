import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:video_player/video_player.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/utils/language_provider.dart';
import 'package:salinkamay/widgets/sign_guide_sheet.dart';
import 'package:salinkamay/utils/voice_provider.dart';
import 'package:salinkamay/widgets/app_header.dart';
import 'package:salinkamay/widgets/custom_bottom_nav.dart';
import 'package:salinkamay/widgets/signs_list_button.dart';
import 'package:salinkamay/widgets/signs_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Tagalog word/phrase -> English words with that meaning, from the name lists.
final Map<String, List<String>> tagalogToEnglish = () {
  final m = <String, List<String>>{
    // Both WANT and LIKE are "gusto"; WANT is played.
    'GUSTO': ['WANT'],
    'KAMUSTA': ['HELLO'],
    'HINDI KO ALAM': ["DON'T KNOW"],
    'MAWALANG GALANG': ['EXCUSE ME'],
    'MAWALANG-GALANG': ['EXCUSE ME'],
    'MAWALANG GALANG PO': ['EXCUSE ME'],
  };
  englishNames.forEach((label, en) {
    if (label == 'RIGHT') return; // KANAN is a direction, not the CORRECT sign
    m.putIfAbsent(displayNames[label] ?? label, () => []).add(en);
  });
  return m;
}();

/// English number words at words[i] ("five", "twenty-one", "two hundred fifty"):
/// (number, words used), or null.
(int, int)? englishNumberAt(List<String> words, int i) {
  const small = [
    'zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight',
    'nine', 'ten', 'eleven', 'twelve', 'thirteen', 'fourteen', 'fifteen',
    'sixteen', 'seventeen', 'eighteen', 'nineteen',
  ];
  const tens = [
    'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', 'ninety',
  ];
  const scales = {
    'thousand': 1000, 'million': 1000000,
    'billion': 1000000000, 'trillion': 1000000000000,
  };
  // Value of "seven", "forty" or "forty-two"; -1 if not a number word.
  int value(String w) {
    final s = small.indexOf(w);
    if (s >= 0) return s;
    final p = w.split('-');
    final t = tens.indexOf(p[0]);
    if (t < 0 || p.length > 2) return -1;
    if (p.length == 1) return (t + 2) * 10;
    final o = small.indexOf(p[1]);
    return o >= 1 && o <= 9 ? (t + 2) * 10 + o : -1;
  }

  int total = 0, part = 0, used = 0;
  int room = 1000; // the next number word must be smaller than this
  int lastScale = 1000000000000000;
  for (int k = i; k < words.length; k++) {
    final w = words[k].toLowerCase();
    final v = value(w);
    if (v >= 0 && v < room && (v > 0 || used == 0)) {
      part += v;
      room = v >= 20 && v % 10 == 0 ? 10 : 0;
    } else if (w == 'hundred' && part >= 1 && part <= 9) {
      part *= 100;
      room = 100;
    } else if (scales.containsKey(w) && part > 0 && scales[w]! < lastScale) {
      lastScale = scales[w]!;
      total += part * lastScale;
      part = 0;
      room = 1000;
    } else if (w == 'and' && used > 0 && room >= 100 &&
        k + 1 < words.length && value(words[k + 1].toLowerCase()) > 0) {
      continue; // "one hundred and five"
    } else {
      break;
    }
    used = k - i + 1;
  }
  return used == 0 ? null : (total + part, used);
}

class TextToFslScreen extends StatefulWidget {
  const TextToFslScreen({super.key});

  @override
  State<TextToFslScreen> createState() => _TextToFslScreenState();
}

class _TextToFslScreenState extends State<TextToFslScreen> {
  final TextEditingController _textController = TextEditingController();

  // Voice to text (mic button)
  final SpeechToText _speech = SpeechToText();
  bool _speechReady = false;
  bool _isListening = false;
  bool _heardPlayed = false;

  /// Play what the mic heard (once per listen), even if no "final" result arrives.
  void _playHeard() {
    if (_heardPlayed) return;
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    _heardPlayed = true;
    // Give the mic a moment to release audio before the videos start.
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _playSequence(text);
    });
  }

  VideoPlayerController? _videoPlayerController;
  VideoPlayerController? _idleController;
  int _sequenceId = 0;
  String? _lastPlayedText;
  bool _lastFromList = false; // last sign came from the sign list (replay it as a video name)

  final List<double> _speeds = [1.0, 1.25, 1.5, 2.0, 3.0, 0.5];
  int _speedIndex = 3; // starts at 2.0x every time the screen opens
  double get _currentSpeed => _speeds[_speedIndex];

  final Map<String, bool> _assetExistenceCache = {};

  // Typing language follows the English/Tagalog setting in Settings.
  // In English "mother" plays NANAY.
  bool get _englishInput => !_isTagalogUi;

  // English word/phrase -> sign labels with that meaning.
  static final Map<String, List<String>> _englishToSign = () {
    final m = <String, List<String>>{};
    void add(String en, String tl) =>
        m.putIfAbsent(en.trim().toUpperCase(), () => []).add(tl);
    // Extra English words that play the same sign. Add new ones here (sign label -> words).
    const aliases = <String, List<String>>{
      'AKO': ['ME', 'MYSELF'],
      'TAYO': ['US'],
      'KAMI': ['US'],
      'SILA': ['THEM'],
      'KAYO': ['YOU GUYS'],
      // Avatar sign videos named in English.
      'GOODBYE': ['GOODBYE'],
      'DAAN': ['HUNDRED'],
      'BILYON': ['BILLION'],
      'TRILYON': ['TRILLION'],
      'LIBO': ['THOUSAND'],
      'MILYON': ['MILLION'],
      'HELLO 2 B': ['HELLO', 'HI'],
      'GOOD MORNING': ['GOOD MORNING'],
      'GOOD AFTERNOON': ['GOOD AFTERNOON'],
      'GOOD EVENING': ['GOOD EVENING'],
      'HOW ARE YOU 2': ['HOW ARE YOU'],
      'NICE TO MEET YOU 2 A': ['NICE TO MEET YOU'],
      'YES 2': ['YES'],
      'NO 2': ['NO'],
      'PLEASE': ['PLEASE'],
      'THANK YOU 2 B': ['THANK YOU', 'THANKS'],
      'SORRY 2': ['SORRY'],
      'HELP': ['HELP'],
      'WANT': ['WANT'],
      'LIKE': ['LIKE'],
      'NONE A': ['NONE'],
      'CORRECT A': ['CORRECT', 'RIGHT'],
      'WRONG': ['WRONG'],
      'OKAY': ['OKAY', 'OK'],
      'NEED A': ['NEED'],
      'UNDERSTAND': ['UNDERSTAND'],
      'DONT KNOW A': ["DON'T KNOW", 'DONT KNOW'],
      'AGAIN 2': ['AGAIN'],
      'MORE': ['MORE'],
      'DONE': ['DONE'],
      'EXCUSE ME': ['EXCUSE ME'],
      'SAME A': ['SAME'],
      'DIFFERENT': ['DIFFERENT'],
      'NAME A': ['NAME'],
      'FRIEND': ['FRIEND'],
      'HERE': ['HERE'],
      'THERE': ['THERE'],
      'NOW': ['NOW'],
      'LATER A': ['LATER'],
      'MONEY': ['MONEY'],
      'NOT YET': ['NOT YET'],
      'ALREADY': ['ALREADY'],
      'ALWAYS': ['ALWAYS'],
      'NEVER': ['NEVER'],
      'BECAUSE': ['BECAUSE'],
      'WITH': ['WITH'],
      'MANY': ['MANY'],
      'ALL A': ['ALL'],
      'VERY': ['VERY'],
      'ALSO': ['ALSO'],
      'I-ME': ['I', 'ME', 'MYSELF'],
      'AMBULANCE 2': ['AMBULANCE'],
      'FIRE 2': ['FIRE'],
      'POLICE 2': ['POLICE'],
      'WHAT 2': ['WHAT'],
      'WHO 2': ['WHO'],
      'WHERE 2': ['WHERE'],
      'WHEN 2': ['WHEN'],
      'WHY 2': ['WHY'],
      'HOW 2': ['HOW'],
      'HOW MUCH 2': ['HOW MUCH'],
      'WHAT IS YOUR NAME 2': ['WHAT IS YOUR NAME'],
      'MY NAME IS 2 A': ['MY NAME IS'],
      'I DONT UNDERSTAND 2': ["I DON'T UNDERSTAND", 'I DONT UNDERSTAND'],
      'PLEASE REPEAT 2': ['PLEASE REPEAT'],
      'PLEASE SIGN SLOWLY 2': ['PLEASE SIGN SLOWLY'],
      "YOURE WELCOME 2": ["YOU'RE WELCOME", 'YOURE WELCOME'],
      'I LOVE YOU 2': ['I LOVE YOU'],
      'I NEED HELP 2': ['I NEED HELP'],
      'IM FINE 2': ["I'M FINE", 'IM FINE'],
    };
    for (final e in aliases.entries) {
      for (final en in e.value) {
        add(en, e.key);
      }
    }
    englishNames.forEach((tl, en) {
      // "HE/SHE" -> "he" or "she"; "COUSIN (FEMALE)" -> "cousin female" or "cousin".
      for (final alt in en.replaceAll(RegExp(r'[()]'), '').split('/')) {
        add(alt, tl);
      }
      if (en.contains('(')) add(en.replaceAll(RegExp(r'\s*\(.*?\)'), ''), tl);
    });
    return m;
  }();

  /// English phrase at words[i] (longest first) that has a sign video:
  /// (video path, words used, English text), or null.
  Future<(String, int, String)?> _englishSignAt(List<String> words, int i) async {
    for (int len = (words.length - i).clamp(1, 4); len >= 1; len--) {
      final phrase = words.sublist(i, i + len).join(' ');
      // A full video name ("CORRECT B", "HELLO 2 A") plays that video, said without the 2/A/B.
      final plain = signVariantBase(phrase.toUpperCase());
      if (len > 1 && plain != phrase.toUpperCase()) {
        final exact = await _getValidAssetPath(phrase);
        if (exact != null) return (exact, len, plain.toLowerCase());
      }
      // Also try without "s", "ed" or "ing" ("needs", "needed", "liking" play NEED, LIKE).
      final forms = [phrase];
      if (phrase.length > 3 && phrase.endsWith('s')) forms.add(phrase.substring(0, phrase.length - 1));
      if (phrase.length > 4 && phrase.endsWith('es')) forms.add(phrase.substring(0, phrase.length - 2));
      if (phrase.length > 4 && phrase.endsWith('ed')) {
        forms.add(phrase.substring(0, phrase.length - 2));
        forms.add(phrase.substring(0, phrase.length - 1));
      }
      if (phrase.length > 5 && phrase.endsWith('ing')) {
        forms.add(phrase.substring(0, phrase.length - 3));
        forms.add('${phrase.substring(0, phrase.length - 3)}e');
      }
      for (final p in forms) {
        for (final label in _englishToSign[p.toUpperCase()] ?? const []) {
          final path = await _getValidAssetPath(label);
          if (path != null) return (path, len, phrase.toLowerCase());
        }
      }
    }
    return null;
  }

  /// Tagalog phrase at words[i] (longest first) whose sign video has an English
  /// name ("KAIBIGAN" plays FRIEND): (video path, words used, text), or null.
  Future<(String, int, String)?> _tagalogSignAt(List<String> words, int i) async {
    for (int len = (words.length - i).clamp(1, 4); len >= 1; len--) {
      final phrase = words.sublist(i, i + len).join(' ');
      for (final en in tagalogToEnglish[phrase.toUpperCase()] ?? const <String>[]) {
        for (final label in _englishToSign[en] ?? const <String>[]) {
          final path = await _getValidAssetPath(label);
          if (path != null) return (path, len, phrase.toLowerCase());
        }
      }
    }
    return null;
  }

  final FlutterTts _tts = FlutterTts();
  bool _speakerOn = true;
  bool _ttsReady = false;

  String? _voiceKey; // gender + language last applied

  // Slow voice, male or female as chosen in Settings.
  // [english]: ENG mode speaks with an English voice, TAG mode with a Filipino one.
  Future<void> _setupTts({required bool english}) async {
    final male = Provider.of<VoiceProvider>(context, listen: false).isMale;
    if (!_ttsReady) {
      _ttsReady = true;
      await _tts.awaitSpeakCompletion(true);
      // Use Google's engine if installed; phone-brand engines often sound robotic.
      try {
        final engines = (await _tts.getEngines as List?) ?? [];
        if (engines.contains('com.google.android.tts')) {
          await _tts.setEngine('com.google.android.tts');
        }
      } catch (_) {}
      // Too slow makes it choppy/robotic; 0.4 is slow but still natural.
      await _tts.setSpeechRate(0.4);
    }
    final key = '$male-$english';
    if (_voiceKey == key) return;
    _voiceKey = key;
    for (final tag in english ? ['en-US', 'en-GB'] : ['fil-PH', 'tl-PH', 'en-US']) {
      try {
        final ok = await _tts.isLanguageAvailable(tag);
        if (ok == true || ok == 1) {
          await _tts.setLanguage(tag);
          break;
        }
      } catch (_) {}
    }
    final found = await applyVoiceGender(_tts, male: male, english: english);
    if (english && !found) {
      // No male/female English voice found: still switch to an English voice,
      // otherwise the last Filipino voice keeps reading the English words.
      try {
        final voices = (await _tts.getVoices as List?) ?? [];
        Map? pick;
        int pickRank = 999;
        for (final v in voices) {
          if (v is! Map) continue;
          final locale = '${v['locale']}'.toLowerCase();
          if (!locale.startsWith('en')) continue;
          int rank = locale.startsWith('en-us') ? 0 : 1;
          if ('${v['name']}'.toLowerCase().contains('network')) rank += 2;
          if (rank < pickRank) {
            pickRank = rank;
            pick = v;
          }
        }
        if (pick != null) {
          await _tts.setVoice({'name': '${pick['name']}', 'locale': '${pick['locale']}'});
        }
      } catch (_) {}
    }
    await _tts.setPitch(voicePitch(male: male, found: found));
  }

  String _labelFromAsset(String assetPath) {
    final file = assetPath.split('/').last;
    final dot = file.lastIndexOf('.');
    final name = dot != -1 ? file.substring(0, dot) : file;
    // Say "babae", not the "(BATA)" part of "BABAE (BATA)".
    return displayLabel(name)
        .replaceAll(RegExp(r'\s*\(.*?\)'), '')
        .replaceAll('-', ' ')
        .toLowerCase();
  }

  Future<void> _toggleSpeaker() async {
    setState(() => _speakerOn = !_speakerOn);
    if (_speakerOn) {
      await _setupTts(english: _englishInput);
    } else {
      await _tts.stop();
    }
  }

  String get _speedLabel {
    final speed = _currentSpeed;
    if (speed == speed.roundToDouble()) {
      return '${speed.toStringAsFixed(1)}x';
    }
    return '${speed}x';
  }

  @override
  void initState() {
    super.initState();
    _startIdle();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showIntroGuide();
    });
  }

  // Shown every time the screen opens: what Text to FSL is for.
  Future<void> _showIntroGuide() {
    final tl = _isTagalogUi;
    String t(String en, String fil) => tl ? fil : en;
    // [icon, color, short title, one-line text]
    final items = <(IconData, Color, String, String)>[
      (
        Icons.keyboard_rounded,
        const Color(0xFF38BDF8),
        t('Type it', 'I-type'),
        t('Type a word or sentence. The avatar signs it in FSL.',
            'Mag-type ng salita o pangungusap. Ime-sign ito ng avatar sa FSL.')
      ),
      (
        Icons.record_voice_over_rounded,
        const Color(0xFFFBBF24),
        t('English or Tagalog', 'English o Tagalog'),
        t('Both work. The voice says each word as the sign plays.',
            'Parehong gumagana. Sinasabi ng boses ang bawat salita habang nagpe-play ang sign.')
      ),
      (
        Icons.spellcheck_rounded,
        const Color(0xFFC084FC),
        t('No sign? Fingerspell', 'Walang sign? Spelling'),
        t('Words without a sign are spelled letter by letter.',
            'Ang salitang walang sign ay isa-isang letra ang ime-sign.')
      ),
      (
        Icons.sign_language_rounded,
        const Color(0xFF34D399),
        t('Check the list, spell it right', 'Basahin ang list, tamang spelling'),
        t('Tap the white SIGNS button at the top to read the sign list first. Type the word with the correct spelling, or it will not match a sign.',
            'Pindutin ang puting MGA SIGN button sa itaas para basahin muna ang sign list. I-type nang tama ang spelling, kung hindi ay hindi ito tutugma sa sign.')
      ),
      (
        Icons.mic_rounded,
        const Color(0xFFF472B6),
        t('Speak instead of typing', 'Magsalita sa halip na mag-type'),
        t('Tap the mic and say the sentence. It becomes text and the avatar signs it.',
            'Pindutin ang mic at sabihin ang pangungusap. Magiging text ito at ime-sign ng avatar.')
      ),
      (
        Icons.slow_motion_video_rounded,
        const Color(0xFF60A5FA),
        t('Speed and replay', 'Bilis at ulitin'),
        t('Tap 1x to make the avatar slower or faster, and the replay button to watch it again.',
            'Pindutin ang 1x para bumagal o bumilis ang avatar, at ang replay button para panoorin ulit.')
      ),
    ];
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: const Color(0xFF1E293B),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFF3B82F6), width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // No icon on very short screens (landscape), so the text still fits
              if (MediaQuery.sizeOf(dialogContext).height >= 480) ...[
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF2B6BFF),
                ),
                child: const Icon(Icons.sign_language_rounded,
                    color: Colors.white, size: 34),
              ),
              const SizedBox(height: 14),
              ],
              Text(
                t('What is Text to FSL?', 'Ano ang Text to FSL?'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                t('Turns your text into Filipino Sign Language.',
                    'Ginagawang Filipino Sign Language ang text mo.'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final it in items)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: it.$2.withOpacity(0.14),
                            border: Border.all(color: it.$2, width: 1.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(it.$1, color: it.$2, size: 28),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(it.$3,
                                        style: TextStyle(
                                            color: it.$2,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 2),
                                    Text(it.$4,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            height: 1.3)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2B6BFF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(t('Got it', 'Sige'),
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Idle loop shown while no sign plays. It starts and ends in the rest pose the
  // sign videos start in, so switching to a sign (and back) is seamless.
  Future<void> _startIdle() async {
    final c = VideoPlayerController.asset('assets/images/avatar_idle.mp4');
    try {
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0);
    } catch (_) {
      c.dispose();
      return; // keeps showing the still picture
    }
    if (!mounted) {
      c.dispose();
      return;
    }
    _idleController = c;
    if (_videoPlayerController == null) await c.play();
    setState(() {});
  }

  void _pauseIdle() {
    _idleController?.pause();
    _idleController?.seekTo(Duration.zero);
  }

  void _resumeIdle() {
    _idleController?.seekTo(Duration.zero);
    _idleController?.play();
  }

  bool get _isTagalogUi =>
      Provider.of<LanguageProvider>(context, listen: false).isTagalog;

  void _showSnack(String en, String tl) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(_isTagalogUi ? tl : en)));
  }

  /// Mic button: listen once, put the words in the text box, then play the signs.
  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      _playHeard();
      return;
    }

    if (!_speechReady) {
      _speechReady = await _speech.initialize(
        onStatus: (status) {
          if ((status == 'done' || status == 'notListening') && mounted) {
            final wasListening = _isListening;
            setState(() => _isListening = false);
            if (wasListening) _playHeard();
          }
        },
        onError: (error) {
          if (mounted) setState(() => _isListening = false);
          if (error.errorMsg != 'error_no_match' && error.errorMsg != 'error_speech_timeout') {
            _showSnack('Voice input error. Please try again.', 'May error sa voice input. Subukan ulit.');
          } else {
            _showSnack('No speech heard. Please try again.', 'Walang narinig. Subukan ulit.');
          }
        },
      );
    }
    if (!_speechReady) {
      _showSnack(
        'Voice input is not available. Allow microphone access and try again.',
        'Hindi magamit ang voice input. Payagan ang mikropono at subukan ulit.',
      );
      return;
    }

    // Prefer Filipino if the phone supports it, otherwise the phone's default language
    String? localeId;
    try {
      final locales = await _speech.locales();
      for (final l in locales) {
        final id = l.localeId.toLowerCase();
        // ENG mode listens in English, TAG mode in Filipino.
        if (_englishInput
            ? id.startsWith('en')
            : (id.startsWith('fil') || id.startsWith('tl'))) {
          localeId = l.localeId;
          break;
        }
      }
    } catch (_) {}

    await _tts.stop();
    if (!mounted) return;
    _heardPlayed = false;
    setState(() => _isListening = true);

    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
      ),
      onResult: (result) {
        if (!mounted) return;
        _textController.text = result.recognizedWords;
        _textController.selection = TextSelection.collapsed(
          offset: _textController.text.length,
        );
        if (result.finalResult) {
          setState(() => _isListening = false);
          _playHeard();
        }
      },
    );
  }

  @override
  void dispose() {
    _speech.cancel();
    _sequenceId++;
    _tts.stop();
    _videoPlayerController?.dispose();
    _idleController?.dispose();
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

  static const Map<String, int> _scaleWords = {
    'hundred': 100, 'thousand': 1000, 'libo': 1000,
    'million': 1000000, 'milyon': 1000000,
    'billion': 1000000000, 'bilyon': 1000000000,
    'trillion': 1000000000000, 'trilyon': 1000000000000,
  };

  static const List<String> _ones = [
    'ZERO', 'ISA', 'DALAWA', 'TATLO', 'APAT', 'LIMA', 'ANIM', 'PITO', 'WALO', 'SIYAM',
  ];
  static const List<String> _teens = [
    'SAMPU', 'LABING-ISA', 'LABINDALAWA', 'LABINTATLO', 'LABING-APAT',
    'LABINLIMA', 'LABING-ANIM', 'LABIMPITO', 'LABINGWALO', 'LABINSIYAM',
  ];
  static const List<String> _tens = [
    '', '', 'DALAWAMPU', 'TATLUMPU', 'APATNAPU', 'LIMAMPU',
    'ANIMNAPU', 'PITUMPU', 'WALUMPU', 'SIYAMNAPU',
  ];

  /// Tagalog number labels for [n] (matching video file names).
  /// Large numbers are signed as the count, then the unit, then the rest
  /// (100 -> ISA DAAN, 250000 -> DALAWA DAAN LIMAMPU LIBO).
  static List<String> _numberLabels(int n) {
    if (n < 10) return [_ones[n]];
    if (n < 20) return [_teens[n - 10]];
    if (n < 100) {
      final t = _tens[n ~/ 10];
      final o = n % 10;
      if (o == 0) return [t];
      // e.g. 91 -> signs for "9" then "1".
      return [_ones[n ~/ 10], _ones[o]];
    }
    const scales = [
      [1000000000000, 'TRILYON'],
      [1000000000, 'BILYON'],
      [1000000, 'MILYON'],
      [1000, 'LIBO'],
      [100, 'DAAN'],
    ];
    for (final s in scales) {
      final unit = s[0] as int;
      if (n >= unit) {
        final rest = n % unit;
        final labels = [..._numberLabels(n ~/ unit), s[1] as String];
        if (rest > 0) labels.addAll(_numberLabels(rest));
        return labels;
      }
    }
    return [];
  }

  /// Spoken Tagalog for [n], e.g. 91 -> "siyamnapu't isa", 191 -> "isang daan siyamnapu't isa".
  static String _numberSpeech(int n) {
    if (n < 10) return _ones[n].toLowerCase();
    if (n < 20) return _teens[n - 10].toLowerCase().replaceAll('-', ' ');
    if (n < 100) {
      final t = _tens[n ~/ 10].toLowerCase();
      final o = n % 10;
      return o == 0 ? t : "$t't ${_ones[o].toLowerCase()}";
    }
    const scales = [
      [1000000000000, 'trilyon'],
      [1000000000, 'bilyon'],
      [1000000, 'milyon'],
      [1000, 'libo'],
      [100, 'daan'],
    ];
    for (final s in scales) {
      final unit = s[0] as int;
      if (n >= unit) {
        final rest = n % unit;
        // Tagalog linker: isang daan, dalawang libo, anim na daan.
        final c = _numberSpeech(n ~/ unit);
        final linked = RegExp(r'[aeiou]$').hasMatch(c)
            ? '${c}ng'
            : c.endsWith('n')
                ? '${c}g'
                : '$c na';
        final text = '$linked ${s[1]}';
        return rest > 0 ? '$text ${_numberSpeech(rest)}' : text;
      }
    }
    return '';
  }

  static const Map<String, int> _tagalogUnits = {
    'daan': 100, 'libo': 1000, 'milyon': 1000000,
    'bilyon': 1000000000, 'trilyon': 1000000000000,
  };

  /// Typed Tagalog count + unit at words[i] ("isang daan", "apat na libo",
  /// "sandaan"): returns [number, words used], or null.
  static List<int>? _tagalogNumberAt(List<String> words, int i) {
    String w(int k) => k < words.length ? words[k].toLowerCase() : '';
    if (w(i) == 'sandaan') return [100, 1];
    if (w(i) == 'sanlibo') return [1000, 1];
    final ones = _ones.map((o) => o.toLowerCase()).toList();
    int count = -1, next = i + 1;
    if (w(i).endsWith('ng') && ones.contains(w(i).substring(0, w(i).length - 2))) {
      count = ones.indexOf(w(i).substring(0, w(i).length - 2)); // isang, dalawang
    } else if (ones.contains(w(i)) && w(i + 1) == 'na') {
      count = ones.indexOf(w(i)); // apat na, anim na, siyam na
      next = i + 2;
    }
    final unit = _tagalogUnits[w(next)];
    if (count < 1 || unit == null) return null;
    return [count * unit, next - i + 1];
  }

  Future<List<String>> _numberAssetPaths(int n) async {
    final paths = <String>[];
    for (final label in _numberLabels(n)) {
      final options = label.split('|');
      final path = await _getValidAssetPath(options[0]);
      if (path != null) {
        paths.add(path);
      } else if (options.length > 1) {
        for (final part in options[1].split('+')) {
          final p = await _getValidAssetPath(part);
          if (p != null) paths.add(p);
        }
      }
    }
    return paths;
  }

  Future<File> _assetToTempFile(String assetPath) async {
    final name = assetPath.split('/').last.replaceAll(RegExp(r"[ ']"), '_');
    final file = File('${Directory.systemTemp.path}/fsl_$name');
    if (!await file.exists()) {
      final data = await rootBundle.load(assetPath);
      await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
    }
    return file;
  }

  Future<void> _playSequence(String text,
      {bool checkLanguage = true, bool fromList = false}) async {
    if (text.trim().isEmpty) return;

    _lastPlayedText = text;
    _lastFromList = fromList;
    final currentSeqId = ++_sequenceId;
    await _tts.stop();
    // Sign list: ENG mode says the English meaning, TAG mode the Tagalog label.
    final speakEnglish = _englishInput && (checkLanguage || fromList);
    if (_speakerOn) await _setupTts(english: speakEnglish);

    final words = text.replaceAll('’', "'").trim().split(RegExp(r'\s+'));
    final List<String> validAssetPaths = [];
    // Index -> text to say for that video (null = say nothing, part of a number).
    final Map<int, String?> speakOverride = {};
    // Indices said with the English voice (typed English in TAG mode).
    final Set<int> englishSpoken = {};
    // Indices said with the Tagalog voice (typed Tagalog in ENG mode).
    final Set<int> tagalogSpoken = {};
    var voiceEnglish = speakEnglish;

    // From the sign list the text is a video name: play exactly that video
    // (e.g. "HELLO 2 B"), not the words "2" and "B" of its name.
    if (fromList) {
      final whole = await _getValidAssetPath(text.trim());
      if (whole != null) {
        validAssetPaths.add(whole);
        words.clear();
      }
    }

    Future<void> addNumber(int n, {String? english}) async {
      final start = validAssetPaths.length;
      validAssetPaths.addAll(await _numberAssetPaths(n));
      for (int k = start; k < validAssetPaths.length; k++) {
        // English voice reads digits itself; Tagalog needs them in words.
        speakOverride[k] =
            k == start ? english ?? (speakEnglish ? '$n' : _numberSpeech(n)) : null;
      }
      if (english != null) englishSpoken.add(start);
    }

    for (int i = 0; i < words.length; i++) {
      // English words play their sign and are said in English (in TAG mode too,
      // unless the word is itself a Tagalog sign).
      if (_englishInput || await _getValidAssetPath(words[i]) == null) {
        final en = await _englishSignAt(words, i);
        if (en != null) {
          speakOverride[validAssetPaths.length] = en.$3;
          englishSpoken.add(validAssetPaths.length);
          validAssetPaths.add(en.$1);
          i += en.$2 - 1;
          continue;
        }
        // Number words ("five", "two hundred fifty") -> Tagalog number signs.
        final number = englishNumberAt(words, i);
        if (number != null) {
          await addNumber(number.$1,
              english: words.sublist(i, i + number.$2).join(' ').toLowerCase());
          i += number.$2 - 1;
          continue;
        }
      }
      // Typed Tagalog hundreds etc. ("ISANG DAAN") -> ISA + DAAN, said "isang daan".
      final tagalog = _tagalogNumberAt(words, i);
      if (tagalog != null) {
        await addNumber(tagalog[0]);
        i += tagalog[1] - 1;
        continue;
      }
      // Tagalog words whose video has an English name ("kaibigan" -> FRIEND).
      if (await _getValidAssetPath(words[i]) == null) {
        final tl = await _tagalogSignAt(words, i);
        if (tl != null) {
          speakOverride[validAssetPaths.length] = tl.$3;
          tagalogSpoken.add(validAssetPaths.length);
          validAssetPaths.add(tl.$1);
          i += tl.$2 - 1;
          continue;
        }
      }
      // Typed numbers (e.g. "21", "1,000", "1 million") -> Tagalog number signs.
      final digits = words[i].replaceAll(',', '');
      if (RegExp(r'^\d+$').hasMatch(digits)) {
        int? n = int.tryParse(digits);
        if (n != null && i + 1 < words.length) {
          final scale = _scaleWords[words[i + 1].toLowerCase()];
          if (scale != null) {
            n *= scale;
            i++;
          }
        }
        if (n != null) {
          await addNumber(n);
          continue;
        }
      }
      // Whole-word signs (e.g. "ANAK NA BABAE", "ISANG MILYON") before
      // fingerspelling; longest phrase (up to 4 words) first.
      int used = 0;
      for (int len = (words.length - i).clamp(1, 4); len > 1; len--) {
        final phrase =
            await _getValidAssetPath(words.sublist(i, i + len).join(' '));
        if (phrase != null) {
          tagalogSpoken.add(validAssetPaths.length);
          validAssetPaths.add(phrase);
          used = len;
          break;
        }
      }
      if (used > 0) {
        i += used - 1;
        continue;
      }
      if (words[i].length > 1) {
        final word = await _getValidAssetPath(words[i]);
        if (word != null) {
          tagalogSpoken.add(validAssetPaths.length);
          validAssetPaths.add(word);
          continue;
        }
      }
      final spellStart = validAssetPaths.length;
      for (final char in words[i].split('')) {
        final digit = int.tryParse(char);
        if (digit != null) {
          await addNumber(digit);
          continue;
        }
        final path = await _getValidAssetPath(char);
        if (path != null) {
          validAssetPaths.add(path);
        }
      }
      // Fingerspelled word: say it as a whole word if it can be pronounced
      // (all letters, has a vowel), otherwise each letter is said.
      final w = words[i].toLowerCase();
      final sayable = w.length > 1 &&
          RegExp(r'^[a-zñ]+$').hasMatch(w) &&
          RegExp(r'[aeiouy]').hasMatch(w);
      if (sayable && validAssetPaths.length > spellStart) {
        for (int k = spellStart; k < validAssetPaths.length; k++) {
          speakOverride[k] = k == spellStart ? w : null;
        }
      }
    }

    if (validAssetPaths.isEmpty) {
      if (_videoPlayerController != null) {
        final oldController = _videoPlayerController;
        _videoPlayerController = null;
        _resumeIdle();
        if (mounted && currentSeqId == _sequenceId) {
          setState(() {});
        }
        await oldController?.dispose();
      }
      return;
    }

    if (fromList && _englishInput) {
      for (int k = 0; k < validAssetPaths.length; k++) {
        if (speakOverride.containsKey(k)) continue;
        final file = validAssetPaths[k].split('/').last;
        final dot = file.lastIndexOf('.');
        final en = englishLabel(dot != -1 ? file.substring(0, dot) : file);
        englishSpoken.add(k);
        speakOverride[k] = en.replaceAll(RegExp(r'\s*\(.*?\)'), '').toLowerCase().replaceAll('/', ' or ');
      }
    }

    Future<void> speech = Future<void>.value();
    for (int i = 0; i < validAssetPaths.length; i++) {
      if (!mounted || currentSeqId != _sequenceId) break;

      final assetPath = validAssetPaths[i];
      VideoPlayerController? nextController;

      try {
        // video_player can't open asset names with spaces (e.g. "ISANG MILYON.mp4"),
        // so play those from a temp-file copy instead.
        nextController = assetPath.contains(RegExp('[ Ñ]'))
            ? VideoPlayerController.file(await _assetToTempFile(assetPath))
            : VideoPlayerController.asset(assetPath);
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
      _pauseIdle();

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

      // Speaker on: say this sign's label (or the whole number) while its video plays.
      final speakText = speakOverride.containsKey(i)
          ? speakOverride[i]
          : _labelFromAsset(assetPath);
      if (_speakerOn && speakText != null) {
        final wantEnglish = englishSpoken.contains(i) ||
            (speakEnglish && !tagalogSpoken.contains(i));
        if (wantEnglish != voiceEnglish) {
          await _tts.stop();
          await _setupTts(english: wantEnglish);
          voiceEnglish = wantEnglish;
        }
        speech = _tts.speak(speakText);
      }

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

      // Wait for the word to finish so signs are read one at a time
      // (but keep going while the rest of the same number is signed).
      final nextSilent =
          speakOverride.containsKey(i + 1) && speakOverride[i + 1] == null;
      if (!nextSilent) {
        await speech.timeout(const Duration(seconds: 8), onTimeout: () {});
      }

      if (currentSeqId != _sequenceId) {
        break;
      }
    }

    if (mounted && currentSeqId == _sequenceId) {
      final oldController = _videoPlayerController;
      _videoPlayerController = null;
      _resumeIdle();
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
      final fromList = _textController.text.trim().isEmpty && _lastFromList;
      _playSequence(text, checkLanguage: !fromList, fromList: fromList);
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
    // Clear focus so the text box doesn't get it back (and open the keyboard) when the sheet closes
    FocusManager.instance.primaryFocus?.unfocus();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SignsSheet(
        labels: videoLabels,
        prefs: prefs,
        manifestOrderLabels: videoLabels,
        // Sign list plays the sign itself, whatever the TAG/ENG mode.
        onPlay: (label) =>
            _playSequence(label, checkLanguage: false, fromList: true),
      ),
    );
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? _darkBg : Colors.white,
      resizeToAvoidBottomInset: true,
      appBar: AppHeader(
        title: context.tr('Text to FSL', 'Text sa FSL'),
        subtitle: context.tr('Filipino Sign Language', 'Wikang Senyas ng Pilipino'),
        gradient: isDark ? AppTheme.darkGradient : AppTheme.blueGradient,
        onBack: () {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            Navigator.pushReplacementNamed(context, '/home');
          }
        },
        actions: [
          IconButton(
            icon: Icon(
              _speakerOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              color: Colors.white,
              size: 22,
            ),
            onPressed: _toggleSpeaker,
          ),
          SignsListButton(onPressed: () => _showSignsSheet(context)),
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
                idleController: _idleController,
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
                  // Side by side when there is little height (landscape or keyboard open)
                  Wrap(
                    direction: MediaQuery.sizeOf(context).height -
                                MediaQuery.viewInsetsOf(context).bottom <
                            420
                        ? Axis.horizontal
                        : Axis.vertical,
                    spacing: 10,
                    children: [
                  _buildControlButton(
                    label: context.tr('Playback speed', 'Bilis ng pag-play'),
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
                  _buildControlButton(
                    label: context.tr('Replay animation', 'Ulitin ang animation'),
                    onPressed: _replaySequence,
                    child: const Icon(
                      Icons.replay_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Text input field directly above bottom nav
                  Container(
                    height: 56,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFD9D9D9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? AppTheme.accentBlue : Colors.black,
                        width: 1.5,
                      ),
                    ),
                    padding: const EdgeInsets.only(left: 20, right: 6),
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                      controller: _textController,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (value) {
                        final textToPlay =
                            value.isNotEmpty ? value : _textController.text;
                        _playSequence(textToPlay);
                      },
                      cursorColor: isDark ? AppTheme.accentBlue : null,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                        fontSize: 18,
                      ),
                      decoration: InputDecoration(
                        hintText: _isListening
                            ? context.tr('Listening…', 'Nakikinig…')
                            : context.tr('Type here', 'Mag-type dito'),
                        hintStyle: TextStyle(
                          color: isDark ? Colors.white54 : Colors.black87,
                          fontSize: 18,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                        ),
                        // Voice to text
                        Semantics(
                          button: true,
                          label: context.tr('Voice to text', 'Boses sa text'),
                          child: GestureDetector(
                            onTap: _toggleListening,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _isListening
                                    ? const Color(0xFFEF4444)
                                    : (isDark ? AppTheme.accentBlue : const Color(0xFF16469D)),
                                boxShadow: _isListening
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFFEF4444).withValues(alpha: 0.5),
                                          blurRadius: 12,
                                          spreadRadius: 2,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Icon(
                                _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ],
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
              color: isDark ? AppTheme.accentBlue : const Color(0xFF16469D),
              shape: BoxShape.circle,
              border: Border.all(color: isDark ? Colors.white24 : Colors.black, width: 1.5),
            ),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Separate composable/widget for the avatar area: the sign video while one plays,
/// otherwise the idle loop (or the still picture if the loop can't load)
class AvatarArea extends StatelessWidget {
  final VideoPlayerController? controller;
  final VideoPlayerController? idleController;

  const AvatarArea({
    super.key,
    this.controller,
    this.idleController,
  });

  @override
  Widget build(BuildContext context) {
    final c = (controller != null && controller!.value.isInitialized)
        ? controller
        : (idleController != null && idleController!.value.isInitialized)
            ? idleController
            : null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Widget media = c != null
        ? AspectRatio(
            aspectRatio: c.value.aspectRatio,
            child: VideoPlayer(c),
          )
        : Image.asset(
            'assets/images/avatar.png',
            fit: BoxFit.contain,
          );

    if (!isDark) {
      return Container(
        color: Colors.white,
        alignment: Alignment.center,
        child: media,
      );
    }

    // Dark mode: show the white video as a rounded "stage" card instead of a hard-edged box.
    // Bottom padding keeps the card above the text box.
    return Container(
      color: _darkBg,
      alignment: Alignment.center,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: AppTheme.accentBlue.withValues(alpha: 0.6),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.accentBlue.withValues(alpha: 0.25),
              blurRadius: 24,
              spreadRadius: 1,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27),
          child: media,
        ),
      ),
    );
  }
}

const Color _darkBg = Color(0xFF0F172A);
