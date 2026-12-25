import 'package:flutter/material.dart';
import 'package:salinkamay/utils/language_provider.dart';

/// White "SIGNS" header button that opens the sign list. It pulses a few times
/// when the screen opens so it is noticed.
class SignsListButton extends StatefulWidget {
  final VoidCallback onPressed;
  const SignsListButton({super.key, required this.onPressed});

  @override
  State<SignsListButton> createState() => _SignsListButtonState();
}

class _SignsListButtonState extends State<SignsListButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..repeat(reverse: true, count: 12);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Padding(
      padding: const EdgeInsets.only(left: 2, right: 12),
      child: Tooltip(
        message: context.tr('Sign list', 'Listahan ng sign'),
        child: ScaleTransition(
          scale: Tween(begin: 1.0, end: 1.12).animate(
            CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white, Color(0xFFEDF2F7)],
              ),
              border: Border.all(color: const Color(0xFFD5DFEA), width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x59000000),
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: radius,
                onTap: widget.onPressed,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 54, minHeight: 52),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/images/signs_hands.png',
                        height: 30,
                        filterQuality: FilterQuality.medium,
                      ),
                      const SizedBox(height: 1),
                      Text(
                        context.tr('SIGNS', 'MGA SIGN'),
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(
                          color: Color(0xFF1E3AAF),
                          fontSize: 11,
                          height: 1.2,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
