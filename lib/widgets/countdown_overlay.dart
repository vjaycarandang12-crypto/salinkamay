import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/timer_controller.dart';

class CountdownOverlay extends StatelessWidget {
  const CountdownOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final timerController = Provider.of<TimerController>(context);

    if (!timerController.isCountingDown) return const SizedBox.shrink();

    return Container(
      color: Colors.black.withOpacity(0.4),
      child: Stack(
        children: [
          // Large Countdown Number
          Center(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(timerController.currentCountdown),
              tween: Tween(begin: 1.5, end: 1.0),
              duration: const Duration(milliseconds: 300),
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: Text(
                    '${timerController.currentCountdown}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 120,
                      fontWeight: FontWeight.w900,
                      shadows: [
                        Shadow(
                          color: Colors.black45,
                          blurRadius: 20,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Cancel Button
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Center(
              child: IconButton(
                iconSize: 48,
                onPressed: () => timerController.cancelCountdown(),
                icon: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
