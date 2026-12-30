import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/widgets/custom_bottom_nav.dart';
import 'package:salinkamay/widgets/face_overlay.dart';
import 'package:salinkamay/widgets/hand_overlay.dart';
import 'package:salinkamay/widgets/sign_guide_sheet.dart';
import 'package:salinkamay/widgets/signs_list_button.dart';
import 'package:salinkamay/widgets/signs_sheet.dart';
import 'package:salinkamay/utils/language_provider.dart';
import 'package:salinkamay/utils/voice_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Tuning values
const int HOLD_FRAME_THRESHOLD = 12; // frames a sign must be held to be added
const double MIN_CONFIDENCE = 0.80; // ignore predictions below this
const double TTS_SPEECH_RATE = 0.4; // flutter_tts: 0.5 is normal speed
const int MOTION_REPLACE_WINDOW_MS = 1000; // static letters added this long before a motion started get replaced by it
const int MOTION_DISPLAY_MS = 1000;
const int signCooldownMs = 1000;
const double UNRECOGNIZED_CONFIDENCE = 0.40; // rejected motion below this = "not recognized" (no guess shown)

const ambiguousGroups = [
  ['V', '2'],
];

const Map<String, String> displayNames = {
  'TAPOSNA': 'TAPOS NA',
  'INGATKA': 'INGAT KA',
  'ALAMKO': 'ALAM KO',
  'ANONGGINAGAWAMO': 'ANONG GINAGAWA MO',
  'ANONGPANGALANMO': 'ANONG PANGALAN MO',
  'DALAWANGBUWAN': 'DALAWANG BUWAN',
  'DALAWANGLINGGO': 'DALAWANG LINGGO',
  'DALAWANGTAON': 'DALAWANG TAON',
  'GUSTOMOKUMAIN': 'GUSTO MO KUMAIN',
  'GUTOMAKO': 'GUTOM AKO',
  'HINDIKOALAM': 'HINDI KO ALAM',
  'HINDIKONAIINTINDIHAN': 'HINDI KO NAIINTINDIHAN',
  'ISANGBUWAN': 'ISANG BUWAN',
  'ISANGLINGGO': 'ISANG LINGGO',
  'ISANGTAON': 'ISANG TAON',
  'KAMUSTAKA': 'KAMUSTA KA',
  'MABUTIAKO': 'MABUTI AKO',
  'MABUTINAMAN': 'MABUTI NAMAN',
  'MAGANDANGARAW': 'MAGANDANG ARAW',
  'MAGANDANGGABI': 'MAGANDANG GABI',
  'MAGANDANGHAPON': 'MAGANDANG HAPON',
  'MAGANDANGTANGHALI': 'MAGANDANG TANGHALI',
  'MAHUSAYAKO': 'MAHUSAY AKO',
  'MASAYAAKONGMAKILALAKA': 'MASAYA AKONG MAKILALA KA',
  'NAIINTINDIHANKO': 'NAIINTINDIHAN KO',
  'PASENSYAKANA': 'PASENSYA KA NA',
  'TATLONGBUWAN': 'TATLONG BUWAN',
  'TATLONGTAON': 'TATLONG TAON',
  'UMINOMNANGTUBIG': 'UMINOM NANG TUBIG',
  'UUWINAAKO': 'UUWI NA AKO',
  'GOODMORNING': 'MAGANDANG UMAGA',
  'MGAANAK': 'MGA ANAK',
  'SYA': 'SIYA',
  'PLEASE': 'PAKIUSAP',
  'EARTHQUAKE': 'LINDOL',
  'FLOOD': 'BAHA',
  'LANDSLIDE': 'PAGGUHO NG LUPA',
  'TYPHOON': 'BAGYO',
  'VOLCANICERUPTION': 'PAGPUTOK NG BULKAN',
  "ACCIDENT": "AKSIDENTE",
  "AGAIN": "ULIT",
  "ALL": "LAHAT",
  "ALSO": "DIN",
  "AMBULANCE": "AMBULANSIYA",
  "AMBULANCE2": "AMBULANSIYA",
  "ANGRY": "GALIT",
  "APRIL": "ABRIL",
  "AUGUST": "AGOSTO",
  "AUNT": "TITA",
  "BABY": "SANGGOL",
  "BAD": "MASAMA",
  "BATHROOM": "BANYO",
  "BEAUTIFUL": "MAGANDA",
  "BECAUSE": "DAHIL",
  "BIG": "MALAKI",
  "BILLION": "BILYON",
  "BOOK": "LIBRO",
  "BREAD": "TINAPAY",
  "BROTHER": "KAPATID NA LALAKI",
  "BUY": "BUMILI",
  "CHILD": "BATA",
  "CHURCH": "SIMBAHAN",
  "CLASSROOM": "SILID-ARALAN",
  "COME": "HALIKA",
  "CORRECT": "TAMA",
  "COUSIN": "PINSAN",
  "DANGER": "PANGANIB",
  "DAY": "ARAW",
  "DECEMBER": "DISYEMBRE",
  "DIFFERENT": "IBA",
  "DOCTOR": "DOKTOR",
  "DON'TKNOW": "HINDI KO ALAM",
  "DON'TKNOW2": "HINDI KO ALAM",
  "DONE": "TAPOS NA",
  "DRINK": "UMINOM",
  "DRINK2": "UMINOM",
  "EAT": "KUMAIN",
  "EXAM": "PAGSUSULIT",
  "EXCITED": "NASASABIK",
  "EXCUSEME": "MAWALANG-GALANG PO",
  "FAST": "MABILIS",
  "FAST2": "MABILIS",
  "FATHER": "TATAY",
  "FEBRUARY": "PEBRERO",
  "FEVER": "LAGNAT",
  "FIRE": "SUNOG",
  "FORGET": "KALIMUTAN",
  "FRIDAY": "BIYERNES",
  "FRIEND": "KAIBIGAN",
  "GIVE": "IBIGAY",
  "GO": "PUMUNTA",
  "GOOD": "MABUTI",
  "GOODAFTERNOON": "MAGANDANG HAPON",
  "GOODBYE": "PAALAM",
  "GOODEVENING": "MAGANDANG GABI",
  "GRANDFATHER": "LOLO",
  "GRANDMOTHER": "LOLA",
  "HANDSOME": "GUWAPO",
  "HAPPY": "MASAYA",
  "HE": "SIYA",
  "HELLO": "KUMUSTA",
  "HELP": "TULONG",
  "HERE": "DITO",
  "HOME": "BAHAY",
  "HOSPITAL": "OSPITAL",
  "HOW": "PAANO",
  "HOWAREYOU": "KUMUSTA KA",
  "HOWMUCH": "MAGKANO",
  "HOWMUCH.2": "MAGKANO",
  "HOWMUCH2": "MAGKANO",
  "HUNDRED": "DAAN",
  "HUNGRY": "GUTOM",
  "HUNGRY2": "GUTOM",
  "I'MFINE": "MABUTI AKO",
  "IMFINE": "MABUTI AKO",
  "IDON'TUNDERSTAND": "HINDI KO NAIINTINDIHAN",
  "ILOVEYOU": "MAHAL KITA",
  "ILOVEYOU.2": "MAHAL KITA",
  "INEEDHELP": "KAILANGAN KO NG TULONG",
  "JANUARY": "ENERO",
  "JULY": "HULYO",
  "JUNE": "HUNYO",
  "KNOW": "ALAM",
  "LATER": "MAMAYA",
  "LEFT": "KALIWA",
  "LIKE": "GUSTO",
  "LOVE": "PAG-IBIG",
  "MANY": "MARAMI",
  "MARCH": "MARSO",
  "MARKET": "PALENGKE",
  "MAY": "MAYO",
  "MAYBE": "SIGURO",
  "MEDICINE": "GAMOT",
  "MILK": "GATAS",
  "MILLION": "MILYON",
  "MONDAY": "LUNES",
  "MONEY": "PERA",
  "MONTH": "BUWAN",
  "MORE": "PA",
  "MOTHER": "NANAY",
  "MY": "AKING",
  "MYNAMEIS": "ANG PANGALAN KO AY",
  "MYNAMEIS2": "ANG PANGALAN KO AY",
  "NAME": "PANGALAN",
  "NEED": "KAILANGAN",
  "NEVER": "HINDI KAILANMAN",
  "NICETOMEETYOU": "IKINAGAGALAK KITANG MAKILALA",
  "NO": "HINDI",
  "NOTYET": "HINDI PA",
  "NOVEMBER": "NOBYEMBRE",
  "NOW": "NGAYON",
  "NURSE": "NARS",
  "OCTOBER": "OKTUBRE",
  "OKAY": "SIGE",
  "PAIN": "SAKIT",
  "PAPER": "PAPEL",
  "PEN": "BOLPEN",
  "PLEASEREPEAT": "PAKIULIT",
  "PLEASESIGNSLOWLY": "PAKIBAGALAN ANG PAG-SIGN",
  "POLICE": "PULIS",
  "REMEMBER": "TANDAAN",
  "RICE": "KANIN",
  "RIGHT": "KANAN",
  "SAD": "MALUNGKOT",
  "SAME": "PAREHO",
  "SATURDAY": "SABADO",
  "SCARED": "TAKOT",
  "SCHOOL": "PAARALAN",
  "SEPTEMBER": "SETYEMBRE",
  "SHE": "SIYA",
  "SICK": "MAY SAKIT",
  "SISTER": "KAPATID NA BABAE",
  "SISTER2": "KAPATID NA BABAE",
  "SIT": "UMUPO",
  "SLEEP": "MATULOG",
  "SLOW": "MABAGAL",
  "SMALL": "MALIIT",
  "SORRY": "PASENSYA NA",
  "STAND": "TUMAYO",
  "STOP": "TIGIL",
  "STORE": "TINDAHAN",
  "STUDENT": "ESTUDYANTE",
  "SUNDAY": "LINGGO",
  "TEACHER": "GURO",
  "THANKYOU": "SALAMAT",
  "THANKYOU2": "SALAMAT",
  "THERE": "DOON",
  "THEY": "SILA",
  "THINK": "ISIP",
  "THIRSTY": "UHAW",
  "THOUSAND": "LIBO",
  "THURSDAY": "HUWEBES",
  "TIRED": "PAGOD",
  "TODAY": "NGAYONG ARAW",
  "TOMORROW": "BUKAS",
  "TRILLION": "TRILYON",
  "TUESDAY": "MARTES",
  "UNCLE": "TITO",
  "UNDERSTAND": "NAIINTINDIHAN",
  "VERY": "NAPAKA",
  "WAIT": "SANDALI",
  "WANT": "GUSTO",
  "WATER": "TUBIG",
  "WE": "KAMI",
  "WEDNESDAY": "MIYERKULES",
  "WEEK": "LINGGO",
  "WHAT": "ANO",
  "WHAT2": "ANO",
  "WHATISYOURNAME": "ANONG PANGALAN MO",
  "WHEN": "KAILAN",
  "WHERE": "SAAN",
  "WHO": "SINO",
  "WHY": "BAKIT",
  "WITH": "KASAMA",
  "WORK": "TRABAHO",
  "WRONG": "MALI",
  "YEAR": "TAON",
  "YES": "OO",
  "YESTERDAY": "KAHAPON",
  "YOU": "IKAW",
  "YOU'REWELCOME": "WALANG ANUMAN",
  "YOUR": "IYONG",
  "NONE": "WALA",
  "BACK": "LIKOD",
  "BICYCLE": "BISIKLETA",
  "BUS": "BUS",
  "CAMERA": "KAMERA",
  "CAR": "KOTSE",
  "CHEAP": "MURA",
  "COMPUTER": "KOMPYUTER",
  "DOWN": "BABA",
  "EXPENSIVE": "MAHAL",
  "FAR": "MALAYO",
  "FREE": "LIBRE",
  "FRONT": "HARAP",
  "INSIDE": "LOOB",
  "INTERNET": "INTERNET",
  "JEEPNEY": "JEEPNEY",
  "MOTORCYCLE": "MOTORSIKLO",
  "NEAR": "MALAPIT",
  "OUTSIDE": "LABAS",
  "PAY": "MAGBAYAD",
  "PHONE": "TELEPONO",
  "PRICE": "PRESYO",
  "SELL": "MAGBENTA",
  "TRICYCLE": "TRAYSIKEL",
  "UP": "TAAS",
  "VIDEOCALL": "VIDEO CALL",
  "VIDEO": "VIDEO",
  "I-ME": "AKO", // the pronoun; plain "I" is the letter
  "AIRPLANE": "EROPLANO",
  "AIRPLANE2": "EROPLANO",
  "BOAT": "BANGKA",
  "HOT": "MAINIT",
  "RAINY": "MAULAN",
  "SUNNY": "MAARAW",
  "FAR2": "MALAYO",
  "PAY2": "MAGBAYAD",
  "TYPHOON2": "BAGYO",
  "ARM": "BRASO",
  "BIRD": "IBON",
  "BLACK": "ITIM",
  "BLUE": "ASUL",
  "BROWN": "KAYUMANGGI",
  "CARABAO": "KALABAW",
  "CARPENTER": "KARPINTERO",
  "CAT": "PUSA",
  "CHICKEN": "MANOK",
  "COOK": "KUSINERO",
  "COLD": "MALAMIG",
  "COW": "BAKA",
  "DOG": "ASO",
  "DRESS": "BESTIDA",
  "DRIVER": "DRAYBER",
  "EARS": "TAINGA",
  "EYES": "MATA",
  "FARMER": "MAGSASAKA",
  "FISHERMAN": "MANGINGISDA",
  "FISH": "ISDA",
  "FOOT": "PAA",
  "GREEN": "BERDE",
  "HAIR": "BUHOK",
  "HAND": "KAMAY",
  "HAT": "SUMBRERO",
  "HEAD": "ULO",
  "INTERPRETER": "INTERPRETER",
  "LEG": "BINTI",
  "MOUTH": "BIBIG",
  "NOSE": "ILONG",
  "ORANGE": "KAHEL",
  "PANTS": "PANTALON",
  "PINK": "ROSAS",
  "RED": "PULA",
  "SHOES": "SAPATOS",
  "SLIPPER": "TSINELAS",
  "STOMACH": "TIYAN",
  "TEETH": "NGIPIN",
  "TSHIRT": "T-SHIRT",
  "UNIFORM": "UNIPORME",
  "VENDOR": "TINDERO",
  "VIOLET": "LILA",
  "WHITE": "PUTI",
  "YELLOW": "DILAW",
};
// Numbers stay as digits on screen but are spoken as Tagalog words, e.g. 27 -> dalawampu't pito
const List<String> _tagalogOnes = [
  '', 'isa', 'dalawa', 'tatlo', 'apat', 'lima', 'anim', 'pito', 'walo', 'siyam',
];
const Map<int, String> _tagalogTeens = {
  10: 'sampu', 11: 'labing-isa', 12: 'labindalawa', 13: 'labintatlo',
  14: 'labing-apat', 15: 'labinlima', 16: 'labing-anim', 17: 'labimpito',
  18: 'labingwalo', 19: 'labinsiyam',
};
const List<String> _tagalogTens = [
  '', '', 'dalawampu', 'tatlumpu', 'apatnapu', 'limampu', 'animnapu', 'pitumpu', 'walumpu', 'siyamnapu',
];

String? _tagalogNumber(String l) {
  final n = int.tryParse(l.trim());
  if (n == null || n < 0 || n > 99) return null;
  if (n == 0) return 'sero';
  if (n < 10) return _tagalogOnes[n];
  if (n < 20) return _tagalogTeens[n];
  final ones = n % 10;
  final tens = _tagalogTens[n ~/ 10];
  return ones == 0 ? tens : "$tens't ${_tagalogOnes[ones]}";
}

/// Replaces each run of digits with its Tagalog word for text-to-speech.
String _speakNumbers(String text) => text
    .replaceAllMapped(RegExp(r'\d+'), (m) => ' ${_tagalogNumber(m[0]!) ?? m[0]} ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String displayLabel(String l) => displayNames[l] ?? signVariantBase(l);

bool _isWordSign(String text) {
  final clean = text.trim();
  final upper = clean.toUpperCase();
  // Numbers (e.g. 27) get no automatic spaces around them, like letters
  if (int.tryParse(clean) != null) return false;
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
  // Emergency warning banner (null = hidden). Unsure = low confidence, user must confirm.
  String? _emergencyLabel;
  double? _emergencyConfidence;
  bool _emergencyUnsure = false;

  bool _isScreenLight = false; // screen used as a light (max brightness, white background)
  bool _hasFlash = true;
  bool showSkeleton = true;
  bool _showHand = true;
  bool _showFace = true;
  bool _isCameraEnabled = true;
  // True while the signs list is open: detection is paused.
  bool _signsListOpen = false;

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
  String? _voiceKey; // gender + language last applied to _tts
  bool _isSpeaking = false;
  bool _autoSpeak = true; // speak each detected sign; on by default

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
    SharedPreferences.getInstance().then((prefs) {
      final on = prefs.getBool('auto_speak') ?? true;
      if (mounted && on != _autoSpeak) setState(() => _autoSpeak = on);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _showDetectionGuide();
      if (!mounted) return;
      // Always start in S/M (static + motion) mode.
      await _setDetectMode('both', saveToPrefs: false, showToast: false);
      _syncNativeCamera().then((_) {
        if (_isNativeCameraActive) {
          _startListeningToPredictions();
        }
      });
    });
  }

  Future<void> _showDetectionGuide() {
    // (icon, color, short title, one-line text)
    final items = <(IconData, Color, String, String)>[
      (
        Icons.back_hand_rounded,
        const Color(0xFF60A5FA),
        _t('HAND SKELETON', 'HAND SKELETON'),
        _t('Make sure the **hand skeleton (lines and dots)** is **on your hands** before signing.',
            'Siguraduhing **nasa kamay mo** ang **hand skeleton (linya at tuldok)** bago mag-sign.')
      ),
      (
        Icons.wb_sunny_rounded,
        const Color(0xFFFDE047),
        _t('PLACE AND LIGHTING', 'LUGAR AT ILAW'),
        _t('Use a **bright place** with light **in front of you**, not behind. A **plain background** works best. In the dark, turn on the **flash**.',
            'Gumamit ng **maliwanag na lugar** na may ilaw **sa harap mo**, hindi sa likod. Mas maganda ang **simpleng background**. Kapag madilim, buksan ang **flash**.')
      ),
      (
        Icons.person_rounded,
        const Color(0xFF2DD4BF),
        _t('DISTANCE', 'LAYO'),
        _t('Stay about **an arm\'s length** away so your **head, chest and both hands** fit in the camera. Only **one person** should be in the camera.',
            'Lumayo nang mga **isang braso** para kita sa camera ang **ulo, dibdib at dalawang kamay**. **Isang tao lang** dapat ang nasa camera.')
      ),
      (
        Icons.pan_tool_alt_rounded,
        const Color(0xFF38BDF8),
        _t('STATIC SIGN', 'STATIC NA SIGN'),
        _t('Letters and numbers. Hold the hand still until it is added. Hold longer to repeat it (e.g. double letters).',
            'Letra at numero. Hawakan nang steady hanggang madagdag. Hawakan nang mas matagal para ulitin (hal. dobleng letra).')
      ),
      (
        Icons.waving_hand_rounded,
        const Color(0xFFFBBF24),
        _t('MOTION SIGN', 'MOTION NA SIGN'),
        _t('Words and phrases. **Start with your hands still**, then **do the whole sign** at normal speed. When you **stop and rest your hands** or **completely hide your hands**, the app reads the **whole motion** as **one word**. Keep your **hands in the camera** while signing, and **pause briefly** before the next word. Letters **J, Z, Ñ** and some numbers also move, so they are read as motion signs.',
            'Salita at parirala. **Magsimula nang steady ang kamay**, tapos **gawin ang buong sign** sa normal na bilis. Kapag **tumigil at ipinahinga ang kamay** o **itinago nang buo ang kamay**, babasahin ang **buong galaw** bilang **isang salita**. Panatilihing **kita ang kamay sa camera** habang nagsa-sign, at **huminto sandali** bago ang susunod na salita. Gumagalaw rin ang mga letrang **J, Z, Ñ** at ilang numero, kaya binabasa ang mga ito bilang motion sign.')
      ),
      (
        Icons.tune_rounded,
        const Color(0xFFC084FC),
        _t('S/M BUTTON', 'S/M BUTTON'),
        _t('S/M = both. S = static only. M = motion only. Tap to switch, hold for details.',
            'S/M = dalawa. S = static lang. M = motion lang. Pindutin para magpalit, pindutin nang matagal para sa detalye.')
      ),
      (
        Icons.sign_language_rounded,
        const Color(0xFF34D399),
        _t('Read the sign list first', 'Basahin muna ang sign list'),
        _t('Tap the white **SIGNS** button at the top. Only listed signs are detected, so learn the FSL signs before you use the camera.',
            'Pindutin ang puting **MGA SIGN** button sa itaas. Mga nasa listahan lang ang nadedetect, kaya aralin muna ang mga FSL sign bago gamitin ang camera.')
      ),
    ];

    final scroll = ScrollController();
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
                _t('How Detection Works', 'Paano Gumagana ang Detection'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                _t('Two kinds of signs, read in two ways.',
                    'Dalawang uri ng sign, dalawang paraan ng pagbasa.'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: _ScrollHint(
                  controller: scroll,
                  label: _t('Scroll for more', 'Mag-scroll para sa iba pa'),
                  child: SingleChildScrollView(
                  controller: scroll,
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
                                    // **word** = highlighted in the card's color.
                                    Text.rich(
                                      TextSpan(children: [
                                        for (final (i, part)
                                            in it.$4.split('**').indexed)
                                          TextSpan(
                                              text: part,
                                              style: i.isOdd
                                                  ? TextStyle(
                                                      color: it.$2,
                                                      fontWeight:
                                                          FontWeight.bold)
                                                  : null),
                                      ]),
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          height: 1.3),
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
                  child: Text(_t('Got it', 'Okay'),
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

  // English mode follows the app language in Settings.
  bool get _isEnglish =>
      !Provider.of<LanguageProvider>(context, listen: false).isTagalog;
  String _label(String l) =>
      _isEnglish ? (englishNames[l] ?? displayLabel(l)) : displayLabel(l);
  String _t(String en, String tl) => _isEnglish ? en : tl;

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

  Future<bool> _setupEnglish() async {
    try {
      await _tts.setLanguage('en-US');
      return true;
    } catch (_) {
      return false;
    }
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
      final isNumber = int.tryParse(text.trim()) != null;
      text = _label(text);
      if (text.trim().isEmpty) {
        flush();
      } else if (text.length == 1 || isNumber) {
        letters.write(text);
      } else {
        flush();
        // Lowercase so TTS says words like "WE" instead of spelling "W E"
        words.add(text.toLowerCase().replaceAll('/', ' or '));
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

  /// Sentence shown above the chips, e.g. "Kamusta Kamusta 27?"
  String _sentenceText() {
    String titleCase(String t) => t
        .split(' ')
        .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');

    final parts = <String>[];
    final letters = StringBuffer();
    void flush() {
      if (letters.isNotEmpty) {
        parts.add(letters.toString());
        letters.clear();
      }
    }

    for (final chip in _recognizedWords) {
      var text = chip;
      for (final exp in _expressionTl.keys.followedBy(const ['None'])) {
        if (text.endsWith(exp)) {
          text = text.substring(0, text.length - exp.length);
          break;
        }
      }
      final isNumber = int.tryParse(text.trim()) != null;
      text = _label(text);
      if (text.trim().isEmpty) {
        flush();
      } else if (text.length == 1 || isNumber) {
        letters.write(text.toUpperCase());
      } else {
        flush();
        parts.add(titleCase(text));
      }
    }
    flush();

    var result = parts.join(' ');
    final lastNonEmpty = _recognizedWords.lastWhere(
      (c) => c.trim().isNotEmpty,
      orElse: () => '',
    );
    if (result.isNotEmpty && lastNonEmpty.endsWith('Questioning')) {
      result = '$result?';
    }
    return result;
  }

  /// Sets language and voice; returns the text to say for [chips], or null.
  Future<String?> _prepareSpeech(List<String> chips, {bool showError = true}) async {
    // Male or female voice, as chosen in Settings.
    final male = Provider.of<VoiceProvider>(context, listen: false).isMale;
    final english = _isEnglish;
    final key = '$male-$english';
    // Set language and voice only when they change (looking up voices on every sign delays the speech)
    if (_voiceKey == key) return _speechTextFor(chips, english);
    if (_voiceKey == null) {
      // Use Google's engine if installed (same as Text to FSL); phone-brand engines often sound robotic.
      try {
        final engines = (await _tts.getEngines as List?) ?? [];
        if (engines.contains('com.google.android.tts')) {
          await _tts.setEngine('com.google.android.tts');
        }
      } catch (_) {}
    }
    final ready = english ? await _setupEnglish() : await _setupTagalog();
    if (!ready) {
      if (showError) {
        _showMessage(_t(
          'English voice not installed. Install it in Settings > Language > Text-to-speech.',
          'Walang Tagalog na boses. I-install ito sa Settings > Language > Text-to-speech.',
        ));
      }
      return null;
    }
    await _tts.setSpeechRate(TTS_SPEECH_RATE);
    final found = await applyVoiceGender(_tts, male: male, english: english);
    await _tts.setPitch(voicePitch(male: male, found: found));
    _voiceKey = key;
    return _speechTextFor(chips, english);
  }

  String? _speechTextFor(List<String> chips, bool english) {
    // English TTS reads digits itself; Tagalog needs them spelled out.
    final speech = _buildSpeechText(chips);
    final text = english ? speech : _speakNumbers(speech);
    return text.isEmpty ? null : text;
  }

  Future<void> _speak() async {
    if (_recognizedWords.isEmpty) return;
    final text = await _prepareSpeech(_recognizedWords);
    if (text == null || !mounted) return;
    setState(() => _isSpeaking = true);
    await _tts.speak(text);
  }

  /// Speaks a sign right after it is detected, when the speaker icon is on.
  Future<void> _speakSign(String chip) async {
    if (!_autoSpeak) return;
    final text = await _prepareSpeech([chip], showError: false);
    if (text == null || !mounted || !_autoSpeak) return;
    await _tts.speak(text);
  }

  Future<void> _toggleAutoSpeak() async {
    setState(() => _autoSpeak = !_autoSpeak);
    if (!_autoSpeak) await _stopSpeaking();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_speak', _autoSpeak);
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
          if (_signsListOpen) return;
          if (event is Map) {
            final motion = event['motion'] as String?;
            if (motion != null && motion.isNotEmpty) {
              if (_signCooldownUntil != null &&
                  DateTime.now().isBefore(_signCooldownUntil!)) {
                return;
              }
              final motionConfidence = (event['confidence'] as num?)
                  ?.toDouble();
              final durationMs = (event['durationMs'] as num?)?.toInt() ?? 0;
              _handleMotionLetter(motion, motionConfidence, durationMs);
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
              // Possible emergency sign: always warn, and let the user confirm it
              if (_isEmergency(clipIgnored) &&
                  (confidence ?? 0) >= UNRECOGNIZED_CONFIDENCE &&
                  _detectMode != 'static') {
                _showEmergency(clipIgnored, unsure: true, confidence: confidence);
                return;
              }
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
      _speakSign(chosenLabel);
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
    if (_isEmergency(chosenLabel)) _showEmergency(chosenLabel, unsure: false);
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
                  Text(
                    context.tr('Select Sign', 'Pumili ng Sign'),
                    style: const TextStyle(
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
        // Same sign again (e.g. double letters): only if it is held much longer.
        if (letter == _lastConfirmedSign &&
            !_hasLostOrChangedSignSinceConfirm &&
            (_isWordSign(letter) ||
                _consecutiveFrames < HOLD_FRAME_THRESHOLD * 2)) {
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
          _speakSign(letter);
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

  void _handleMotionLetter(String m, double? confidence, int durationMs) {
    if (_detectMode == 'static') return;
    final lowerM = m.toLowerCase();

    // Static letters added during the motion, or just before it started,
    // belong to this motion sign and get replaced by it.
    final now = DateTime.now();
    final cutoff = now.subtract(
      Duration(milliseconds: durationMs + MOTION_REPLACE_WINDOW_MS),
    );
    final recentChipsCount =
        _autoChipTimes.where((t) => t.isAfter(cutoff)).length;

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
        // Only remove static letters/numbers, never spaces or word signs
        if (baseText.trim().isNotEmpty && !_isWordSign(baseText)) {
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
      _speakSign(letterToAdd);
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
    if (_isEmergency(m)) {
      _showEmergency(m, unsure: false, confidence: confidence);
    } else if (_emergencyUnsure) {
      _dismissEmergency(); // signed again and it was another word
    }
  }

  // ------------------------------------------------------ Emergency signs

  bool _isEmergency(String label) => emergencyWords.contains(label.trim().toUpperCase());

  void _showEmergency(String label, {required bool unsure, double? confidence}) {
    if (!mounted) return;
    // Don't replace a confirmed warning with an unsure one
    if (unsure && _emergencyLabel != null && !_emergencyUnsure) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _emergencyLabel = label.trim().toUpperCase();
      _emergencyUnsure = unsure;
      _emergencyConfidence = confidence;
    });
  }

  void _dismissEmergency() => setState(() => _emergencyLabel = null);

  // "Add it": the user confirms an unsure emergency sign
  void _confirmEmergency() {
    final label = _emergencyLabel;
    if (label == null) return;
    _addAmbiguousChoice(label); // adds the word and shows the confirmed warning
  }

  Widget _buildEmergencyBanner() {
    final label = _emergencyLabel;
    if (label == null) return const SizedBox.shrink();
    final unsure = _emergencyUnsure;
    final percent = _emergencyConfidence != null ? ' (${(_emergencyConfidence! * 100).toInt()}%)' : '';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(15, 10, 15, 0),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: unsure ? const Color(0xFFEA580C) : const Color(0xFFDC2626),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.red.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(unsure ? Icons.help_rounded : Icons.warning_amber_rounded, color: Colors.white, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      unsure
                          ? _t('POSSIBLE EMERGENCY SIGN', 'POSIBLENG EMERGENCY NA SIGN')
                          : _t('EMERGENCY SIGN', 'EMERGENCY NA SIGN'),
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1),
                    ),
                    Text(
                      unsure ? '${_label(label)}?$percent' : _label(label),
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                tooltip: _t('Dismiss', 'Isara'),
                onPressed: _dismissEmergency,
              ),
            ],
          ),
          if (unsure) ...[
            const SizedBox(height: 4),
            Text(
              _t('Not sure. Ask the person to sign it again, or add it if you are sure.',
                  'Hindi sigurado. Ipaulit ang sign, o idagdag kung sigurado ka.'),
              style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.3),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFFDC2626),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _confirmEmergency,
                  child: Text(_t('Add it', 'Idagdag'), style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _dismissEmergency,
                  child: Text(_t('Dismiss', 'Isara'), style: const TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ------------------------------------------------------ Native camera controls

  // Tap: turn the light off, or on using the flash (screen light if the phone has no flash)
  Future<void> _toggleFlash() async {
    if (_isFlashOn || _isScreenLight) {
      await _setLights(torch: false, screen: false);
      return;
    }
    await _checkHasFlash();
    await _setLights(torch: _hasFlash, screen: !_hasFlash);
  }

  Future<void> _checkHasFlash() async {
    try {
      final res = await _nativeChannel.invokeMethod('hasFlash');
      if (res is bool && mounted) setState(() => _hasFlash = res);
    } catch (e) {
      debugPrint("Failed to check flash: $e");
    }
  }

  Future<void> _setLights({required bool torch, required bool screen}) async {
    setState(() {
      _isFlashOn = torch && _hasFlash;
      _isScreenLight = screen;
    });
    try {
      await _nativeChannel.invokeMethod('setLights', {'torch': _isFlashOn, 'screen': screen});
    } catch (e) {
      debugPrint("Failed to set lights: $e");
    }
  }

  // Hold: choose Flash and/or Screen light
  Future<void> _showFlashMenu(BuildContext btnContext) async {
    await _checkHasFlash();
    if (!mounted || !btnContext.mounted) return;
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

    Widget row(String label, String? note, bool value, ValueChanged<bool>? onChanged) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: onChanged == null ? Colors.white38 : Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (note != null)
                  Text(note, style: const TextStyle(color: Colors.white38, fontSize: 11)),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: const Color(0xFF2B6BFF),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: onChanged,
          ),
        ],
      );
    }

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
                width: 180,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    row(
                      context.tr('Flash', 'Flash'),
                      _hasFlash ? null : context.tr('Not available', 'Wala sa phone na ito'),
                      _isFlashOn,
                      _hasFlash
                          ? (val) async {
                              await _setLights(torch: val, screen: _isScreenLight);
                              setMenuState(() {});
                            }
                          : null,
                    ),
                    const SizedBox(height: 4),
                    row(
                      context.tr('Screen light', 'Ilaw ng screen'),
                      null,
                      _isScreenLight,
                      (val) async {
                        await _setLights(torch: _isFlashOn, screen: val);
                        setMenuState(() {});
                      },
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
                        Text(
                          context.tr('Hand', 'Kamay'),
                          style: const TextStyle(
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
                        Text(
                          context.tr('Face', 'Mukha'),
                          style: const TextStyle(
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
    if (_isCameraEnabled && (_isFlashOn || _isScreenLight)) {
      await _setLights(torch: false, screen: false); // light off with camera
    }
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
      final last = _recognizedWords.lastIndexWhere((w) => w.trim().isNotEmpty);
      if (last < 0) {
        _recognizedWords.clear(); // only spaces left
      } else {
        _removeSignAt(last);
      }
      _resetHoldLock();
    });
  }

  /// Removes the sign at [index] with the spaces around it.
  /// Keeps one space if there are signs on both sides, so they stay separate words.
  void _removeSignAt(int index) {
    int start = index;
    int end = index + 1;
    while (start > 0 && _recognizedWords[start - 1].trim().isEmpty) {
      start--;
    }
    while (end < _recognizedWords.length && _recognizedWords[end].trim().isEmpty) {
      end++;
    }
    final hadSpace = start < index || end > index + 1;
    final keepSpace = hadSpace && start > 0 && end < _recognizedWords.length;
    _recognizedWords.replaceRange(start, end, keepSpace ? const [' '] : const []);
  }

  void _clearAll() {
    HapticFeedback.mediumImpact();
    if (_isSpeaking) _stopSpeaking();
    setState(() {
      _recognizedWords.clear();
      _emergencyLabel = null;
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

  // Colors for the cards/sheet below the camera, following the app's dark/light mode
  // Screen light forces light colors so the whole screen gives off light
  bool get _isDarkUi =>
      !_isScreenLight && Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
  Color get _cardColor => _isDarkUi ? const Color(0xFF1E293B) : Colors.white;
  Color get _sheetColor => _isDarkUi ? const Color(0xFF0F172A) : Colors.white;
  Color get _textColor => _isDarkUi ? Colors.white : const Color(0xFF1E293B);
  Color get _subTextColor => _isDarkUi ? Colors.white60 : const Color(0xFF64748B);
  Color get _mutedColor => _isDarkUi ? Colors.white38 : const Color(0xFF94A3B8);
  Color get _lineColor => _isDarkUi ? Colors.white24 : const Color(0xFFCBD5E1);
  Color get _faintLineColor => _isDarkUi ? Colors.white12 : const Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    final isDark = !_isScreenLight && Provider.of<ThemeProvider>(context).isDarkMode;
    final bgColor = _isScreenLight
        ? Colors.white
        : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5FF));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Theme(
        data: isDark
            ? ThemeData.dark().copyWith(scaffoldBackgroundColor: bgColor)
            : Theme.of(context).copyWith(scaffoldBackgroundColor: bgColor),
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

                        // Cards sit on a solid sheet sliding over the camera
                        Container(
                          padding: const EdgeInsets.only(top: 6),
                          decoration: BoxDecoration(
                            color: _isScreenLight
                                ? Colors.white
                                : _isDarkUi
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFFF1F5FF),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(24),
                            ),
                          ),
                          child: Column(
                            children: [
                              _buildEmergencyBanner(),
                              _buildDetectedSignCard(),
                              _buildAiNote(),
                              _buildRecognizedWordsCard(),
                              const SizedBox(height: 100), // bottom nav clearance
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              // (c) Camera Control Buttons Column (Top-Right of Camera preview box)
              Positioned(
                top: 22,
                right: 27,
                child: AnimatedBuilder(
                  animation: _scrollController,
                  builder: (context, child) {
                    final cameraHeight =
                        (MediaQuery.of(context).size.width - 30) * 4 / 3;
                    final offset = _scrollController.hasClients
                        ? _scrollController.offset
                        : 0.0;
                    // Sheet top (cameraHeight + 20 - offset) vs. buttons bottom (~22 + 212)
                    final overlap = offset - (cameraHeight + 20 - 250);
                    final opacity = (1 - overlap / 60).clamp(0.0, 1.0);
                    return IgnorePointer(
                      ignoring: opacity < 0.5,
                      child: Opacity(opacity: opacity, child: child),
                    );
                  },
                  child: _buildControlButtonsColumn(),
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
          destinations: [
            NavigationRailDestination(
              icon: const Icon(Icons.home_filled),
              label: Text(_t('Home', 'Simula')),
            ),
            NavigationRailDestination(
              icon: const Icon(Icons.camera_alt),
              label: Text(_t('Camera', 'Kamera')),
            ),
            const NavigationRailDestination(
              icon: Icon(Icons.forum_rounded),
              label: Text('FSL'),
            ),
            NavigationRailDestination(
              icon: const Icon(Icons.settings),
              label: Text(_t('Settings', 'Mga Setting')),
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
                            _buildEmergencyBanner(),
                            _buildDetectedSignCard(),
                            _buildAiNote(),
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
    final cleanLabel = _label(label);
    final confPercent = confidence != null ? (confidence * 100).toInt() : 0;

    if (isAccepted) {
      return [
        TextSpan(text: _t("Detected: ", "Na-detect: ")),
        TextSpan(
          text: cleanLabel,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        TextSpan(text: " ($confPercent%)"),
      ];
    }

    final lowerReason = (reason ?? '').toLowerCase();

    if ((lowerReason.contains("low conf") || lowerReason.contains("low confidence")) &&
        (confidence ?? 0) < UNRECOGNIZED_CONFIDENCE) {
      return [TextSpan(text: _t("Sign not recognized. Try again, signing slowly.", "Hindi nakilala ang sign. Ulitin nang dahan-dahan."))];
    }

    if (lowerReason.contains("low conf") ||
        lowerReason.contains("low confidence")) {
      return [
        TextSpan(text: _t("Not sure: ", "Hindi sigurado: ")),
        TextSpan(
          text: cleanLabel,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        TextSpan(text: _t(" ($confPercent%). Try again, signing slowly.", " ($confPercent%). Ulitin nang dahan-dahan.")),
      ];
    } else if (lowerReason.contains("too short")) {
      return [TextSpan(text: _t("Sign too short. Sign it a little slower.", "Masyadong maikli. Bagalan nang kaunti."))];
    } else if (lowerReason.contains("too slow") ||
        lowerReason.contains("insufficient wrist travel") ||
        lowerReason.contains("too still") ||
        lowerReason.contains("movement") ||
        lowerReason.contains("travel")) {
      return [
        TextSpan(text: _t("Not enough movement. Move your hand more.", "Kulang ang galaw. Igalaw pa ang kamay.")),
      ];
    } else if (lowerReason.contains("start mismatch") ||
        lowerReason.contains("start") ||
        lowerReason.contains("hand shape")) {
      return [
        TextSpan(text: _t("Wrong start hand shape for ", "Mali ang simulang hugis ng kamay para sa ")),
        TextSpan(
          text: cleanLabel,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const TextSpan(text: "."),
      ];
    } else {
      return [
        TextSpan(text: _t("Not sure: ", "Hindi sigurado: ")),
        TextSpan(
          text: cleanLabel,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        TextSpan(text: _t(". Try again, signing slowly.", ". Ulitin nang dahan-dahan.")),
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
              Container(
                color: const Color(0xFF0B1220),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                      child: const Icon(Icons.videocam_off_rounded, color: Colors.white38, size: 36),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isCameraEnabled
                          ? context.tr('Starting camera…', 'Binubuksan ang camera…')
                          : context.tr('Camera is off', 'Naka-off ang camera'),
                      style: const TextStyle(color: Colors.white54, fontSize: 14),
                    ),
                  ],
                ),
              ),

            // Screen light: bright white frame over the camera edges (lights the face)
            if (_isScreenLight && _isCameraEnabled)
              const Positioned.fill(
                child: IgnorePointer(child: CustomPaint(painter: _ScreenLightPainter())),
              ),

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
                      expression: context.tr(_faceExpression, _expressionTl[_faceExpression] ?? _faceExpression),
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
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _isHandDetected
                        ? const Color(0xE616A34A)
                        : const Color(0x99000000),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isHandDetected ? Icons.back_hand_rounded : Icons.do_not_touch_rounded,
                        size: 14,
                        color: _isHandDetected ? Colors.white : Colors.redAccent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _isHandDetected
                            ? context.tr('Hand detected', 'May nakitang kamay')
                            : context.tr('No hand detected', 'Walang nakitang kamay'),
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

            // Subtle frame around the preview
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white12, width: 1.5),
                  ),
                ),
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
      tlLine = 'Mode: Static at Motion';
    } else if (mode == 'static') {
      enLine = 'Mode: Static only';
      tlLine = 'Mode: Static lang';
    } else {
      enLine = 'Mode: Motion only';
      tlLine = 'Mode: Motion lang';
    }

    final spans = <TextSpan>[
      TextSpan(
        text: '${_t(enLine, tlLine)}\n',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.white,
          fontSize: 16,
        ),
      ),
      TextSpan(
        text: _t('Hold the button to see info',
            'Pindutin nang matagal para sa info'),
        style: const TextStyle(color: Colors.white, fontSize: 14),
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
      backgroundColor: _sheetColor,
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
                    color: _lineColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  _t('Detection Mode', 'Paraan ng Pagkilala'),
                  style: TextStyle(
                    color: _textColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildModeTile(
                sheetContext: sheetContext,
                mode: 'both',
                title: _t('Static + Motion', 'Static at Motion'),
                description: _t('Detects hand shapes and moving signs',
                    'Nakikilala ang hand shape at mga sign na may galaw'),
              ),
              _buildModeTile(
                sheetContext: sheetContext,
                mode: 'static',
                title: _t('Static only', 'Static lang'),
                description: _t('Detects hand shapes only',
                    'Hand shape lang ang nakikilala'),
              ),
              _buildModeTile(
                sheetContext: sheetContext,
                mode: 'motion',
                title: _t('Motion only', 'Motion lang'),
                description: _t('Detects moving signs only',
                    'Mga sign na may galaw lang ang nakikilala'),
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
          color: isSelected ? const Color(0xFF3B82F6) : _textColor,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          description,
          style: TextStyle(
            color: _textColor.withOpacity(0.9),
            fontSize: 15,
          ),
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_circle_rounded, color: Color(0xFF3B82F6))
          : Icon(Icons.radio_button_unchecked_rounded,
              color: _mutedColor),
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
        Builder(
          builder: (btnContext) {
            return _buildControlButton(
              icon: _isFlashOn
                  ? Icons.flash_on
                  : _isScreenLight
                      ? Icons.light_mode_rounded
                      : Icons.flash_off,
              isActive: _isFlashOn || _isScreenLight,
              enabled: _isCameraEnabled,
              onTap: _toggleFlash,
              onLongPress: () => _showFlashMenu(btnContext),
            );
          },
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
          icon: _isCameraEnabled ? Icons.videocam_rounded : Icons.videocam_off_rounded,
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
          activeColor: _detectMode == 'static'
              ? const Color(0xFF16A34A) // S = green
              : _detectMode == 'motion'
                  ? const Color(0xFFF97316) // M = orange
                  : const Color(0xFF2B6BFF), // S/M = blue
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
    Color activeColor = const Color(0xFF2B6BFF),
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      onLongPress: enabled ? onLongPress : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isActive && enabled
              ? activeColor
              : const Color(0x80000000),
          border: Border.all(
            color: isActive && enabled ? Colors.white38 : Colors.white24,
            width: 1.2,
          ),
          boxShadow: isActive && enabled
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.5),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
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

  static const Map<String, String> _expressionTl = {
    'Happy': 'Masaya',
    'Neutral': 'Normal',
    'Questioning': 'Nagtatanong',
    'Negative': 'Negatibo',
  };

  Widget _buildExpressionPill(String label, Color dotColor) {
    final isSelected =
        _faceExpression.trim().toLowerCase() == label.toLowerCase();
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 116,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isSelected
            ? dotColor.withValues(alpha: 0.85)
            : const Color(0x80000000),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? Colors.white54 : Colors.white12,
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? Colors.white : dotColor,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
            context.tr(label, _expressionTl[label] ?? label),
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white70,
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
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
          // Shrinks instead of overflowing on narrow phones.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: isCompact
                  ? const Text(
                    'Camera Translator',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                  : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Camera Translator',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr('FSL to Text/Voice', 'FSL sa Text/Boses'),
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(
                  _autoSpeak ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                onPressed: _toggleAutoSpeak,
              ),
              SignsListButton(onPressed: () => _showSignsSheet(context)),
            ],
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
    // Stop detecting while the list is open; resume when it closes.
    final pauseCamera = _isCameraEnabled;
    setState(() => _signsListOpen = true);
    if (pauseCamera) {
      try {
        await _nativeChannel.invokeMethod('toggleCameraActiveState');
      } catch (_) {}
    }
    if (!context.mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SignsSheet(
        labels: allLabels,
        prefs: prefs,
        // Play shows the sign's avatar video in a popup; the list stays open.
        closeOnPlay: false,
        onPlay: (video) => showDialog(
          context: context,
          builder: (_) => SignVideoDialog(
            video: video,
            display: _isEnglish
                ? (englishNames[video] ?? englishLabel(video))
                : displayLabel(video),
          ),
        ),
      ),
    );
    if (pauseCamera) {
      try {
        await _nativeChannel.invokeMethod('toggleCameraActiveState');
      } catch (_) {}
    }
    if (mounted) setState(() => _signsListOpen = false);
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isDarkUi
              ? Colors.white.withValues(alpha: 0.06)
              : AppTheme.accentBlue.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: _isDarkUi
                ? Colors.black.withValues(alpha: 0.3)
                : AppTheme.accentBlue.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
              ),
            ),
            child: const Icon(Icons.sign_language_rounded, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('Detected Sign', 'Na-detect na Sign'),
                  style: TextStyle(color: _subTextColor, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  _detectedLetter != null ? _label(_detectedLetter!) : '—',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _textColor,
                    // Long names (e.g. IKINAGAGALAK KITANG MAKILALA) use smaller text to fit
                    fontSize: _detectedLetter != null && _label(_detectedLetter!).length > 14 ? 18 : 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (_detectedConfidence != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _detectedConfidence! >= 0.8
                    ? const Color(0xFF16A34A)
                    : _detectedConfidence! >= 0.5
                        ? const Color(0xFFD97706)
                        : const Color(0xFFDC2626),
                borderRadius: BorderRadius.circular(20),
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

  Widget _buildAiNote() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.info_rounded, color: Color(0xFFF59E0B), size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              context.tr(
                'SALINKAMAY uses AI and can make mistakes.',
                'Gumagamit ng AI at maaaring magkamali.',
              ),
              style: TextStyle(
                color: _textColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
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
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isDarkUi
              ? Colors.white.withValues(alpha: 0.06)
              : AppTheme.accentBlue.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: _isDarkUi
                ? Colors.black.withValues(alpha: 0.3)
                : AppTheme.accentBlue.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF60A5FA), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                context.tr('Recognized Words', 'Mga Nakilalang Salita'),
                style: TextStyle(
                  color: _textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // The words joined into one readable sentence
          if (!isEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
              decoration: BoxDecoration(
                color: _isDarkUi
                    ? const Color(0xFF0F172A)
                    : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.accentBlue.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      _sentenceText(),
                      style: TextStyle(
                        color: _textColor,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                  // Small copy button
                  IconButton(
                    tooltip: context.tr('Copy text', 'Kopyahin ang text'),
                    visualDensity: VisualDensity.compact,
                    iconSize: 18,
                    icon: Icon(Icons.copy_rounded, color: _subTextColor),
                    onPressed: () async {
                      // read without listening: this runs outside build()
                      final copiedMsg = Provider.of<LanguageProvider>(context, listen: false).isTagalog
                          ? 'Nakopya na'
                          : 'Copied';
                      await Clipboard.setData(ClipboardData(text: _sentenceText()));
                      _showMessage(copiedMsg);
                    },
                  ),
                ],
              ),
            ),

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
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(_isSpeaking
                          ? context.tr('Stop', 'Ihinto')
                          : context.tr('Speak', 'Bigkasin')),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      backgroundColor: const Color(0xFF2B6BFF),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: _faintLineColor,
                      disabledForegroundColor: _mutedColor,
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
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(context.tr('Space', 'Espasyo')),
                    ),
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
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(context.tr('Delete', 'Burahin')),
                    ),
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
              children: [
                Icon(Icons.auto_awesome, color: _mutedColor, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                  context.tr('No words recognized yet', 'Wala pang nakikilalang salita'),
                  style: TextStyle(color: _mutedColor, fontSize: 15),
                ),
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

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (int index = 0; index < _recognizedWords.length; index++)
                      if (_recognizedWords[index].trim().isNotEmpty)
                        Builder(builder: (context) {
                    final token = _recognizedWords[index];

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
                    final formattedText = _label(displayText);
                    final textToShow = isLastQuestion
                        ? '$formattedText?'
                        : formattedText;


                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _removeSignAt(index);
                          _resetHoldLock();
                        });
                      },
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          // Emergency signs stand out in red
                          color: _isEmergency(displayText)
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF2B6BFF),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (dotColor != null) ...[
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: dotColor,
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                              textToShow,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                        }),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  context.tr(
                    'Tap a word to remove it • Hold Delete to clear all',
                    'I-tap ang salita para alisin • Pindutin nang matagal ang Burahin para burahin lahat',
                  ),
                  style: TextStyle(color: _mutedColor, fontSize: 12),
                ),
                  ],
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
      foregroundColor: _isDarkUi ? Colors.white : AppTheme.primaryBlue,
      disabledForegroundColor: _mutedColor,
      side: BorderSide(
        color: disabled
            ? _faintLineColor
            : (_isDarkUi ? Colors.white24 : AppTheme.accentBlue.withValues(alpha: 0.5)),
      ),
      minimumSize: const Size(0, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

/// White frame with a clear rounded window in the middle, like a phone camera's screen flash.
class _ScreenLightPainter extends CustomPainter {
  const _ScreenLightPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final window = RRect.fromRectAndRadius(
      Rect.fromLTRB(size.width * 0.14, size.height * 0.10, size.width * 0.86, size.height * 0.90),
      const Radius.circular(24),
    );
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(window);
    canvas.drawPath(path, Paint()..color = Colors.white.withValues(alpha: 0.9));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


/// Scrollable area that shows a "scroll for more" pill and an always-on scrollbar
/// while there is more content below.
class _ScrollHint extends StatefulWidget {
  final ScrollController controller;
  final String label;
  final Widget child;
  const _ScrollHint({
    required this.controller,
    required this.label,
    required this.child,
  });

  @override
  State<_ScrollHint> createState() => _ScrollHintState();
}

class _ScrollHintState extends State<_ScrollHint> {
  bool _more = true;

  void _update() {
    if (!widget.controller.hasClients) return;
    final pos = widget.controller.position;
    final more = pos.maxScrollExtent > 0 && pos.pixels < pos.maxScrollExtent - 8;
    if (more != _more && mounted) setState(() => _more = more);
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_update);
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scrollbar(
          controller: widget.controller,
          thumbVisibility: true,
          child: widget.child,
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 4,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _more ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2B6BFF),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(color: Colors.black54, blurRadius: 8),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(widget.label,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down_rounded,
                          color: Colors.white, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
