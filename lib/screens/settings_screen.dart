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
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // App banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              decoration: BoxDecoration(
                gradient: isDark ? AppTheme.darkGradient : AppTheme.blueGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Image.asset('assets/images/logo2.png', width: 52, height: 52),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('SALINKAMAY',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5)),
                        SizedBox(height: 2),
                        Text('AI Filipino Sign Language Translator',
                            style: TextStyle(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            _sectionLabel(context.tr('PREFERENCES', 'MGA PREFERENCE'), isDark),
            _buildSettingsCard(
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: _iconBox(
                        isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                        isDark ? Colors.amber : const Color(0xFF6366F1)),
                    title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(isDark
                        ? context.tr('Switch to Light Mode', 'Lumipat sa Light Mode')
                        : context.tr('Switch to Dark Mode', 'Lumipat sa Dark Mode')),
                    value: isDark,
                    onChanged: (value) => themeProvider.toggleTheme(),
                    activeColor: AppTheme.accentBlue,
                  ),
                  const Divider(height: 1, indent: 70),
                  ListTile(
                    leading: _iconBox(Icons.translate_rounded, const Color(0xFF0EA5E9)),
                    title: Text(context.tr('Language', 'Wika'), style: const TextStyle(fontWeight: FontWeight.w600)),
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
                  const Divider(height: 1, indent: 70),
                  // Text-to-speech voice (Camera Translator and Text-to-FSL)
                  ListTile(
                    leading: _iconBox(Icons.record_voice_over_rounded, const Color(0xFF10B981)),
                    title: Text(context.tr('Voice', 'Boses'), style: const TextStyle(fontWeight: FontWeight.w600)),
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
                ],
              ),
            ),
            const SizedBox(height: 22),

            _sectionLabel(context.tr('HELP & INFO', 'TULONG AT IMPORMASYON'), isDark),
            _buildSettingsCard(
              child: Column(
                children: [
                  _buildListTile(context, context.tr('App Guide', 'Gabay sa App'), Icons.help_outline_rounded, const GuideMenuPage(),
                      subtitle: context.tr('How to use the app', 'Paano gamitin ang app'), color: const Color(0xFFF59E0B)),
                  const Divider(height: 1, indent: 70),
                  _buildListTile(context, context.tr('About SALINKAMAY', 'Tungkol sa SALINKAMAY'), Icons.info_outline_rounded, const AboutPage(),
                      subtitle: context.tr('Version 1.0', 'Bersyon 1.0'), color: const Color(0xFF3B82F6)),
                  const Divider(height: 1, indent: 70),
                  _buildListTile(context, context.tr('Developers', 'Mga Developer'), Icons.people_outline, const DevelopersPage(),
                      subtitle: 'Team SALINKAMAY, SLSU', color: const Color(0xFF8B5CF6)),
                  const Divider(height: 1, indent: 70),
                  _buildListTile(context, context.tr('Terms and Conditions', 'Mga Tuntunin at Kundisyon'), Icons.description_outlined, const TermsAndConditionsPage(),
                      color: const Color(0xFF64748B)),
                  const Divider(height: 1, indent: 70),
                  _buildListTile(context, context.tr('Contact Us', 'Makipag-ugnayan sa Amin'), Icons.contact_support_outlined, const ContactUsPage(),
                      color: const Color(0xFFEF4444)),
                ],
              ),
            ),
            const SizedBox(height: 28),

            Center(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.school, size: 32, color: Colors.green),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SLSU Gumaca', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.accentBlue : AppTheme.primaryBlue)),
                          const Text('Southern Luzon State University – Gumaca Campus', style: TextStyle(fontSize: 10)),
                        ],
                      ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(context.tr('Version 1.0\nLast Updated: December 30, 2026', 'Bersyon 1.0\nHuling Update: December 30, 2026'),
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                ],
              ),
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

  Widget _sectionLabel(String text, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: isDark ? AppTheme.accentBlue : AppTheme.primaryBlue,
        ),
      ),
    );
  }

  Widget _iconBox(IconData icon, Color color) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }

  Widget _buildSettingsCard({required Widget child}) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: child,
    );
  }

  Widget _buildListTile(BuildContext context, String title, IconData icon, Widget page, {String? subtitle, Color? color}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      leading: _iconBox(icon, color ?? (isDark ? AppTheme.accentBlue : AppTheme.primaryBlue)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(fontSize: 12)) : null,
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
    );
  }
}
