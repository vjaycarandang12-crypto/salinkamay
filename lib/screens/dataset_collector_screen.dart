import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:salinkamay/utils/language_provider.dart';
import '../controllers/timer_controller.dart';
import '../widgets/timer_bottom_sheet.dart';
import 'dataset_manager_screen.dart';

class DatasetCollectorScreen extends StatefulWidget {
  const DatasetCollectorScreen({super.key});

  @override
  State<DatasetCollectorScreen> createState() => _DatasetCollectorScreenState();
}

class _DatasetCollectorScreenState extends State<DatasetCollectorScreen> {
  static const _nativeChannel = MethodChannel('com.example.salinkamay/camera');
  bool _isNativeCameraActive = false;

  @override
  void initState() {
    super.initState();
    _nativeChannel.setMethodCallHandler((call) async {
      if (call.method == 'openDatasetManager') {
        if (mounted) {
          await _hideNativeCamera();
          if (mounted) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const DatasetManagerScreen(),
              ),
            );
          }
          if (mounted) {
            await _activateNativeRecordingUI();
          }
        }
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // The native camera covers Flutter popups, so show the info first.
      await _showInfo();
      if (mounted) _activateNativeRecordingUI();
    });
  }

  Future<void> _showInfo() {
    final tl = Provider.of<LanguageProvider>(context, listen: false).isTagalog;
    String t(String en, String tag) => tl ? tag : en;
    // (icon, color, title, text)
    final items = <(IconData, Color, String, String)>[
      (
        Icons.dataset_rounded,
        const Color(0xFF38BDF8),
        t('What is it for?', 'Para saan ito?'),
        t('It records hand movements as data for training the AI, so it can learn new signs or read them better.',
            'Nire-record nito ang galaw ng kamay bilang data para sa training ng AI, para matuto ng bagong sign o mas mabasa ang mga ito.'),
      ),
      (
        Icons.groups_rounded,
        const Color(0xFFFBBF24),
        t('Who uses it?', 'Sino ang gumagamit?'),
        t('Team SALINKAMAY and the signers helping them. To translate signs, use Camera Translator instead.',
            'Ang Team SALINKAMAY at ang mga signer na tumutulong sa kanila. Kung magsasalin ng sign, gamitin ang Camera Translator.'),
      ),
      (
        Icons.fiber_manual_record_rounded,
        const Color(0xFFFB7185),
        t('How to record', 'Paano mag-record'),
        t('1. Type the sign name with the correct spelling.\n2. For moving signs, turn on CLIP. For signs with two hands, also turn on 2H.\n3. Tap record, then do the sign. Repeat it several times.',
            '1. I-type ang pangalan ng sign nang tama ang spelling.\n2. Kung gumagalaw ang sign, i-on ang CLIP. Kung dalawang kamay, i-on din ang 2H.\n3. Pindutin ang record, tapos gawin ang sign. Ulitin nang ilang beses.'),
      ),
      (
        Icons.tips_and_updates_rounded,
        const Color(0xFFC084FC),
        t('For good data', 'Para maganda ang data'),
        t('Use a bright place and keep your hands and face in view. Record different people if you can. Delete wrong recordings right away.',
            'Sa maliwanag na lugar, at kita ang kamay at mukha. Mag-record ng iba\'t ibang tao kung kaya. Burahin agad ang maling recording.'),
      ),
      (
        Icons.folder_rounded,
        const Color(0xFF34D399),
        t('Where does it go?', 'Saan napupunta?'),
        t('Only hand and face position numbers are saved on this phone, not photos or videos. Tap DATA to see them. Copy them before you uninstall the app, or they will be deleted. The app learns only after the team trains the AI again.',
            'Mga numero lang ng posisyon ng kamay at mukha ang naka-save sa phone na ito, hindi litrato o video. Pindutin ang DATA para makita. Kopyahin muna bago i-uninstall ang app, dahil mabubura ang mga ito. Matututo lang ang app kapag na-train ulit ng team ang AI.'),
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
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Dataset Collector',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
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
                            color: it.$2.withValues(alpha: 0.14),
                            border: Border.all(color: it.$2, width: 1.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(it.$1, color: it.$2, size: 26),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(it.$3,
                                        style: TextStyle(color: it.$2, fontSize: 16, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 2),
                                    Text(it.$4,
                                        style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.3)),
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
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(t('Got it', 'Okay'),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _activateNativeRecordingUI() async {
    try {
      final timerController = Provider.of<TimerController>(context, listen: false);
      await _syncTimerWithNative(timerController.selectedDuration.seconds);

      await _nativeChannel.invokeMethod('showCamera', {
        'mode': 'record',
        'topOffset': 0.0,
        'leftOffset': 0.0,
        'cardWidth': 0.0, // MATCH_PARENT
        'cardHeight': 0.0, // MATCH_PARENT
      });
      if (mounted) {
        setState(() {
          _isNativeCameraActive = true;
        });
      }
    } on PlatformException catch (e) {
      debugPrint("Failed to show record camera: '${e.message}'.");
    }
  }

  Future<void> _syncTimerWithNative(int seconds) async {
    try {
      await _nativeChannel.invokeMethod('setTimer', {'seconds': seconds});
    } on PlatformException catch (e) {
      debugPrint("Failed to sync timer with native: '${e.message}'.");
    }
  }

  Future<void> _hideNativeCamera() async {
    try {
      await _nativeChannel.invokeMethod('hideCamera');
      if (mounted) {
        setState(() {
          _isNativeCameraActive = false;
        });
      }
    } on PlatformException catch (e) {
      debugPrint("Failed to hide native camera: '${e.message}'.");
    }
  }

  @override
  void dispose() {
    _hideNativeCamera();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Dataset Collector',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          Consumer<TimerController>(
            builder: (context, timerController, child) {
              final label = timerController.selectedDuration.label;
              final isOff = timerController.selectedDuration == TimerDuration.off;
              return TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    builder: (context) => const TimerBottomSheet(),
                  ).then((_) {
                    _syncTimerWithNative(timerController.selectedDuration.seconds);
                  });
                },
                icon: Icon(
                  isOff ? Icons.timer_off_outlined : Icons.timer_outlined,
                  color: isOff ? Colors.white70 : const Color(0xFF2B6BFF),
                  size: 20,
                ),
                label: Text(
                  label,
                  style: TextStyle(
                    color: isOff ? Colors.white70 : const Color(0xFF2B6BFF),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          if (!_isNativeCameraActive)
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
        ],
      ),
    );
  }
}
