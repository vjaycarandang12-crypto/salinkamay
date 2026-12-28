import 'package:flutter/material.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/utils/language_provider.dart';
import 'package:salinkamay/widgets/home_menu_button.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFF),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header Section
              _buildHeader(context),
              
              // 2. Welcome Card
              _buildWelcomeCard(context),
              
              // 3. Menu Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 14, top: 6),
                      child: Text(
                        context.tr('Quick Access', 'Mabilisang Access'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : const Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    HomeMenuButton(
                      title: 'Camera Translator',
                      subtitle: context.tr('Translate signs using your camera', 'Isalin ang mga sign gamit ang camera'),
                      icon: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 30),
                      gradient: AppTheme.blueGradient,
                      onTap: () => Navigator.pushNamed(context, '/camera_translator'),
                    ),
                    HomeMenuButton(
                      title: 'Text to FSL',
                      subtitle: context.tr('Convert text into sign language', 'Gawing sign language ang text'),
                      icon: Image.asset(
                        'assets/images/fsl icon.png',
                        width: 30,
                        height: 30,
                        color: Colors.white,
                      ),
                      gradient: AppTheme.purpleGradient,
                      onTap: () => Navigator.pushNamed(context, '/text_to_fsl'),
                    ),
                    HomeMenuButton(
                      title: 'Settings',
                      subtitle: context.tr('Manage your preferences', 'Ayusin ang iyong mga kagustuhan'),
                      icon: const Icon(Icons.settings_rounded, color: Colors.white, size: 30),
                      gradient: isDark ? AppTheme.darkGradient : AppTheme.tealGradient,
                      onTap: () => Navigator.pushNamed(context, '/settings'),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => Navigator.pushNamed(context, '/dataset_collector'),
                        icon: const Icon(Icons.developer_mode_rounded, size: 18),
                        label: const Text('Dataset Collector'),
                        style: TextButton.styleFrom(
                          foregroundColor: isDark ? Colors.white70 : AppTheme.primaryBlue,
                          backgroundColor: isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : AppTheme.accentBlue.withValues(alpha: 0.08),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                            side: BorderSide(
                              color: isDark ? Colors.white12 : AppTheme.accentBlue.withValues(alpha: 0.25),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        children: [
          Expanded(
            child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/logo2.png',
                    width: 45,
                    height: 45,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Shrinks instead of overflowing on narrow phones
              Expanded(
                child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SALINKAMAY',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF1E293B),
                      letterSpacing: 1.0,
                    ),
                  ),
                  const Text(
                    'AI FILIPINO SIGN LANGUAGE TRANSLATOR',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.accentBlue,
                    ),
                  ),
                ],
              ),
              ),
              ),
            ],
          ),
          ),
          const SizedBox(width: 12),
          // Dot Pattern Placeholder
          _buildDotPattern(context),
        ],
      ),
    );
  }

  Widget _buildDotPattern(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      children: List.generate(
        3,
        (_) => Row(
          children: List.generate(
            4,
            (_) => Container(
              margin: const EdgeInsets.all(2),
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[700] : const Color(0xFFCBD5E1),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeCard(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 220),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF1E293B), Color(0xFF172554)]
              : const [Colors.white, Color(0xFFE8F0FF)],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: isDark ? Colors.white10 : AppTheme.accentBlue.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.accentBlue.withValues(alpha: isDark ? 0.08 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: LayoutBuilder(builder: (context, box) {
        // On narrow phones the avatar and the text both get smaller so they don't overlap
        final avatarWidth = (box.maxWidth * 0.42).clamp(0.0, 150.0);
        final textWidth = (box.maxWidth - 25 - avatarWidth * 0.95).clamp(0.0, 190.0);
        return Stack(
        clipBehavior: Clip.none,
        children: [
          // Soft circle behind the avatar
          Positioned(
            right: 5,
            bottom: 12,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.accentBlue.withValues(alpha: isDark ? 0.35 : 0.25),
                    AppTheme.accentBlue.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(25.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title stays left of the avatar; shrinks instead of running under it
                SizedBox(
                  width: textWidth,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      context.tr('WELCOME TO', 'MALIGAYANG PAGDATING SA'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.accentBlue,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: textWidth,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'SALINKAMAY!',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : const Color(0xFF1E293B),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: textWidth,
                  child: Text(
                    context.tr(
                      'We\'re glad to have you here. Let\'s explore signs together and break communication barriers.',
                      'Masaya kaming narito ka. Tuklasin natin ang mga sign at sama-samang alisin ang hadlang sa komunikasyon.',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey[400] : Colors.grey.shade600,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: textWidth,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: _buildBadges(context),
                  ),
                ),
              ],
            ),
          ),
          // Avatar (overflows the top of the card)
          Positioned(
            right: 0,
            bottom: 0,
            top: -25,
            child: Image.asset(
              'assets/images/MINI AVATAR.png',
              width: avatarWidth,
              fit: BoxFit.contain,
              alignment: Alignment.bottomRight,
            ),
          ),
        ],
      );
      }),
    );
  }

  Widget _buildBadges(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: AppTheme.blueGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.accentBlue.withValues(alpha: isDark ? 0.2 : 0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.verified_user_rounded, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            context.tr('Learn • Translate • Connect', 'Matuto • Isalin • Kumonekta'),
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
