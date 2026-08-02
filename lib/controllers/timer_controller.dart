import 'dart:async';
import 'package:flutter/material.dart';

enum TimerDuration {
  off(0, 'Off'),
  threeSeconds(3, '3s'),
  fiveSeconds(5, '5s'),
  tenSeconds(10, '10s');

  final int seconds;
  final String label;
  const TimerDuration(this.seconds, this.label);
}

class TimerController extends ChangeNotifier {
  TimerDuration _selectedDuration = TimerDuration.off;
  int _currentCountdown = 0;
  bool _isCountingDown = false;
  Timer? _timer;

  TimerDuration get selectedDuration => _selectedDuration;
  int get currentCountdown => _currentCountdown;
  bool get isCountingDown => _isCountingDown;

  void setDuration(TimerDuration duration) {
    _selectedDuration = duration;
    notifyListeners();
  }

  void startCountdown({required VoidCallback onFinished}) {
    if (_selectedDuration == TimerDuration.off) {
      onFinished();
      return;
    }

    _isCountingDown = true;
    _currentCountdown = _selectedDuration.seconds;
    notifyListeners();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_currentCountdown > 1) {
        _currentCountdown--;
        notifyListeners();
      } else {
        cancelCountdown();
        onFinished();
      }
    });
  }

  void cancelCountdown() {
    _timer?.cancel();
    _isCountingDown = false;
    _currentCountdown = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
