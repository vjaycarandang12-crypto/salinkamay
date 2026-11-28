import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CustomBottomNav extends StatefulWidget {
  final int currentIndex;
  const CustomBottomNav({super.key, required this.currentIndex});

  @override
  State<CustomBottomNav> createState() => _CustomBottomNavState();
}

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItemData(this.icon, this.activeIcon, this.label);
}

class _CustomBottomNavState extends State<CustomBottomNav> {
  static const _items = [
    _NavItemData(Icons.home_outlined, Icons.home_rounded, 'Home'),
    _NavItemData(Icons.camera_alt_outlined, Icons.camera_alt_rounded, 'Camera'),
    _NavItemData(Icons.forum_outlined, Icons.forum_rounded, 'FSL'),
    _NavItemData(Icons.settings_outlined, Icons.settings_rounded, 'Settings'),
  ];

  // Starts at -1 so the selected tab animates in when the screen opens
  int _selected = -1;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _selected = widget.currentIndex);
    });
  }

  Future<void> _onTap(int index) async {
    if (index == widget.currentIndex || _navigating) return;
    _navigating = true;
    HapticFeedback.selectionClick();
    setState(() => _selected = index);

    // Let the highlight move before changing screens
    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;

    const routes = ['/home', '/camera_translator', '/text_to_fsl', '/settings'];
    final routeName = routes[index];

    if (index == 0) {
      // Going back to Home: Clear stack and make home the root
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } else if (widget.currentIndex == 0) {
      // From Home to a sub-page: Push it so Home stays underneath
      Navigator.pushNamed(context, routeName);
    } else {
      // From sub-page to sub-page: Replace current to avoid deep stack
      Navigator.pushReplacementNamed(context, routeName);
    }
    _navigating = false;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E3A8A), Color(0xFF1D4ED8)],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: List.generate(_items.length, (i) {
          return Expanded(child: _buildItem(i, _items[i], i == _selected));
        }),
      ),
    );
  }

  Widget _buildItem(int index, _NavItemData item, bool selected) {
    const curve = Curves.easeOutBack;
    const duration = Duration(milliseconds: 320);

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onTap(index),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Pill highlight behind the icon
            // easeOutCubic here: a bouncy curve would push the shadow blur below zero and crash
            AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              width: selected ? 58 : 36,
              height: 32,
              decoration: BoxDecoration(
                color: selected ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.35),
                          blurRadius: 12,
                        ),
                      ]
                    : null,
              ),
              child: AnimatedScale(
                duration: duration,
                curve: curve,
                scale: selected ? 1.1 : 1.0,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Icon(
                    selected ? item.activeIcon : item.icon,
                    key: ValueKey(selected),
                    size: 22,
                    color: selected ? const Color(0xFF1E3A8A) : Colors.white70,
                  ),
                ),
              ),
            ),
            // Small dot under the active tab
            AnimatedContainer(
              duration: duration,
              curve: Curves.easeOut,
              margin: const EdgeInsets.only(top: 4),
              width: selected ? 5 : 0,
              height: 5,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
