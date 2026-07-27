import 'package:flutter/material.dart';

enum AppNavItem { home, camera, fsl, settings }

class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.currentItem,
    this.onItemSelected,
  });

  final AppNavItem currentItem;
  final ValueChanged<AppNavItem>? onItemSelected;

  static const _gradientStart = Color(0xFF2B4FD9);
  static const _gradientEnd = Color(0xFF3B6BFF);

  static const _items = [
    _NavItemData(
      item: AppNavItem.home,
      label: 'Home',
      iconAsset: 'assets/images/home.png',
    ),
    _NavItemData(
      item: AppNavItem.camera,
      label: 'Camera',
      iconAsset: 'assets/images/cam.png',
    ),
    _NavItemData(
      item: AppNavItem.fsl,
      label: 'FSL',
      iconAsset: 'assets/images/text to fsl.png',
    ),
    _NavItemData(
      item: AppNavItem.settings,
      label: 'Settings',
      iconAsset: 'assets/images/settings.png',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [_gradientStart, _gradientEnd],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _items.map((data) {
              final isActive = data.item == currentItem;

              return Expanded(
                child: InkWell(
                  onTap: () => onItemSelected?.call(data.item),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: isActive ? 1 : 0.55,
                        child: Image.asset(
                          data.iconAsset,
                          width: 28,
                          height: 28,
                          color: isActive ? Colors.white : Colors.white70,
                          colorBlendMode: BlendMode.modulate,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        data.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isActive ? FontWeight.w700 : FontWeight.w500,
                          color: isActive ? Colors.white : Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _NavItemData {
  const _NavItemData({
    required this.item,
    required this.label,
    required this.iconAsset,
  });

  final AppNavItem item;
  final String label;
  final String iconAsset;
}
