import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/utils/language_provider.dart';
import 'package:salinkamay/utils/voice_provider.dart';
import 'package:salinkamay/widgets/custom_bottom_nav.dart';
import 'package:salinkamay/screens/settings_subpages.dart';
import 'package:salinkamay/screens/guide_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;
    final languageProvider = Provider.of<LanguageProvider>(context);
    final voiceProvider = Provider.of<VoiceProvider>(context);

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(80),
        child: Container(
          decoration: BoxDecoration(
            gradient: isDark ? AppTheme.darkGradient : AppTheme.blueGradient,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(25),
              bottomRight: Radius.circular(25),
            ),
          ),
          child: AppBar(
            title: Column(
              children: [
                const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(context.tr('Manage your application', 'Ayusin ang iyong app'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal)),
              ],
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  Navigator.pushReplacementNamed(context, '/home');
                }
              },
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Theme Toggle Card
            _buildSettingsCard(
              child: SwitchListTile(
                secondary: Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  color: isDark ? Colors.amber : AppTheme.primaryBlue,
                ),
                title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(isDark
                    ? context.tr('Switch to Light Mode', 'Lumipat sa Light Mode')
                    : context.tr('Switch to Dark Mode', 'Lumipat sa Dark Mode')),
                value: isDark,
                onChanged: (value) => themeProvider.toggleTheme(),
                activeColor: AppTheme.accentBlue,
              ),
            ),
            const SizedBox(height: 15),

            // Language Card (user interface only)
            _buildSettingsCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ListTile(
                  leading: Icon(Icons.translate_rounded, color: isDark ? AppTheme.accentBlue : AppTheme.primaryBlue),
                  title: Text(context.tr('Language', 'Wika'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        _buildLanguageChip('English', !languageProvider.isTagalog, isDark, () => languageProvider.setTagalog(false)),
                        _buildLanguageChip('Tagalog', languageProvider.isTagalog, isDark, () => languageProvider.setTagalog(true)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 15),

            // Text-to-speech voice (Camera Translator and Text-to-FSL)
            _buildSettingsCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ListTile(
                  leading: Icon(Icons.record_voice_over_rounded, color: isDark ? AppTheme.accentBlue : AppTheme.primaryBlue),
                  title: Text(context.tr('Voice', 'Boses'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        _buildLanguageChip(context.tr('Male', 'Lalaki'), voiceProvider.isMale, isDark, () => voiceProvider.setMale(true)),
                        _buildLanguageChip(context.tr('Female', 'Babae'), !voiceProvider.isMale, isDark, () => voiceProvider.setMale(false)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 15),

            // App Guide Card (all guides or one screen)
            _buildSettingsCard(
              child: _buildListTile(
                context,
                context.tr('App Guide', 'Gabay sa App'),
                Icons.help_outline_rounded,
                const GuideMenuPage(),
                subtitle: context.tr('How to use the app', 'Paano gamitin ang app'),
              ),
            ),
            const SizedBox(height: 15),

            // About SALINKAMAY Card
            _buildSettingsCard(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.transparent,
                  child: Image.asset('assets/images/logo2.png'),
                ),
                title: Text(context.tr('About SALINKAMAY', 'Tungkol sa SALINKAMAY'), style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(context.tr('Version 1.0', 'Bersyon 1.0')),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutPage())),
              ),
            ),
            const SizedBox(height: 15),

            // Main Settings List
            _buildSettingsCard(
              child: Column(
                children: [
                  _buildListTile(context, context.tr('Developers', 'Mga Developer'), Icons.people_outline, const DevelopersPage(), subtitle: 'Team SALINKAMAY, SLSU'),
                  const Divider(height: 1),
                  _buildListTile(context, context.tr('Terms and Conditions', 'Mga Tuntunin at Kundisyon'), Icons.description_outlined, const TermsAndConditionsPage()),
                ],
              ),
            ),
            const SizedBox(height: 15),

            // Contact Us Card
            _buildSettingsCard(
              child: _buildListTile(context, context.tr('Contact Us', 'Makipag-ugnayan sa Amin'), Icons.contact_support_outlined, const ContactUsPage()),
            ),
            
            const SizedBox(height: 30),
            
            Image.asset(
              'assets/images/logo2.png',
              width: 100,
              height: 100,
            ),
            Text(
              'SALINKAMAY',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isDark ? AppTheme.accentBlue : AppTheme.primaryBlue,
                letterSpacing: 1.5,
              ),
            ),
            const Text('AI Filipino Sign Language Translator', style: TextStyle(fontSize: 12)),
            const SizedBox(height: 10),
            Container(height: 2, width: 100, color: isDark ? AppTheme.accentBlue : AppTheme.primaryBlue),
            const SizedBox(height: 20),
            Text(context.tr('Version 1.0\nLast Updated: November 28, 2026', 'Bersyon 1.0\nHuling Update: November 28, 2026'), textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: Colors.grey)),
            const SizedBox(height: 20),
            
            // SLSU Logo placeholder
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.school, size: 40, color: Colors.green),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SLSU', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? AppTheme.accentBlue : AppTheme.primaryBlue)),
                    const Text('Southern Luzon State University', style: TextStyle(fontSize: 10)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: CustomBottomNav(currentIndex: 3),
    );
  }

  Widget _buildLanguageChip(String label, bool selected, bool isDark, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: AppTheme.accentBlue,
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : (isDark ? Colors.white70 : AppTheme.primaryBlue),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  Widget _buildSettingsCard({required Widget child}) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: child,
    );
  }

  Widget _buildListTile(BuildContext context, String title, IconData icon, Widget page, {String? subtitle}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      leading: Icon(icon, color: isDark ? AppTheme.accentBlue : AppTheme.primaryBlue),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(fontSize: 12)) : null,
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
    );
  }
}
