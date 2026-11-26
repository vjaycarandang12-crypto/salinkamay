import 'package:salinkamay/screens/camera_translator_screen.dart';
import 'dataset_collector_screen.dart';
import 'package:flutter/material.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/widgets/home_menu_button.dart';
import 'package:salinkamay/widgets/custom_bottom_nav.dart';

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
                  children: [
                    HomeMenuButton(
                      title: 'Camera Translator',
                      subtitle: 'Translate signs using your camera',
                      icon: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 30),
                      gradient: AppTheme.blueGradient,
                      onTap: () => Navigator.pushNamed(context, '/camera_translator'),
                    ),
                    HomeMenuButton(
                      title: 'Text to FSL',
                      subtitle: 'Convert text into sign language',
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
                      subtitle: 'Manage your preferences',
                      icon: const Icon(Icons.settings_rounded, color: Colors.white, size: 30),
                      gradient: isDark ? AppTheme.darkGradient : AppTheme.tealGradient,
                      onTap: () => Navigator.pushNamed(context, '/settings'),
                    ),
                    const SizedBox(height: 30),
                    Center(
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.pushNamed(context, '/dataset_collector'),
                        icon: const Icon(Icons.developer_mode),
                        label: const Text("Dataset Collector"),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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
      bottomNavigationBar: const CustomBottomNav(currentIndex: 0),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SALINKAMAY',
                    style: TextStyle(
                      fontSize: 22,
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
            ],
          ),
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
      height: 220,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.05),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Background Gradient decoration
          Positioned(
            right: 0,
            bottom: 0,
            top: 0,
            child: Container(
              width: 150,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    (isDark ? const Color(0xFF1E293B) : Colors.white).withOpacity(0),
                    Colors.blue.withOpacity(0.05),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(25.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'WELCOME TO',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.accentBlue,
                  ),
                ),
                Text(
                  'SALINKAMAY!',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: 180,
                  child: Text(
                    'We\'re glad to have you here. Let\'s explore signs together and break communication barriers.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey[400] : Colors.grey.shade600,
                      height: 1.5,
                    ),
                  ),
                ),
                const Spacer(),
                _buildBadges(context),
              ],
            ),
          ),
          // Light blue blobs behind the avatar
          Positioned(
            right: 70,
            top: 60,
            child: Container(
              width: 90,
              height: 110,
              decoration: BoxDecoration(
                color: AppTheme.accentBlue.withOpacity(0.15),
                borderRadius: BorderRadius.circular(50),
              ),
            ),
          ),
          Positioned(
            right: 10,
            bottom: 20,
            child: Container(
              width: 150,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.accentBlue.withOpacity(0.15),
                borderRadius: BorderRadius.circular(40),
              ),
            ),
          ),
          // Avatar (overflows the top of the card)
          Positioned(
            right: 0,
            bottom: 0,
            top: -25,
            child: Image.asset(
              'assets/images/MINI AVATAR.png',
              width: 150,
              fit: BoxFit.contain,
              alignment: Alignment.bottomRight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadges(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.1) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.verified_user_rounded, size: 14, color: AppTheme.accentBlue),
          const SizedBox(width: 5),
          Text(
            'Learn • Translate • Connect',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isDark ? AppTheme.accentBlue : Colors.blue.shade800,
            ),
          ),
        ],
      ),
    );
  }
}
