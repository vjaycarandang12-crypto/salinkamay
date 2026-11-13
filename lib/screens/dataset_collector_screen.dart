import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _activateNativeRecordingUI();
    });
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
