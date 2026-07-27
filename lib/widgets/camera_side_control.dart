import 'package:flutter/material.dart';

class CameraSideControl extends StatelessWidget {
  const CameraSideControl({
    super.key,
    required this.label,
    required this.onPressed,
    this.iconAsset,
    this.icon,
  }) : assert(iconAsset != null || icon != null);

  final String label;
  final VoidCallback onPressed;
  final String? iconAsset;
  final Widget? icon;

  static const _buttonColor = Color(0xFF2A2D3E);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: _buttonColor,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 52,
              height: 52,
              child: Center(
                child: iconAsset != null
                    ? Image.asset(
                        iconAsset!,
                        width: 22,
                        height: 22,
                        color: Colors.white,
                        colorBlendMode: BlendMode.srcIn,
                      )
                    : icon,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
