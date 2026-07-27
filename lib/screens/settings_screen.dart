import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/widgets/custom_bottom_nav.dart';
import 'package:salinkamay/screens/settings_subpages.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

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
            title: const Column(
              children: [
                Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
                Text('Manage your application', style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal)),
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
                subtitle: Text(isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode'),
                value: isDark,
                onChanged: (value) => themeProvider.toggleTheme(),
                activeColor: AppTheme.accentBlue,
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
                title: const Text('About SALINKAMAY', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Version 1.0'),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutPage())),
              ),
            ),
            const SizedBox(height: 15),

            // Main Settings List
            _buildSettingsCard(
              child: Column(
                children: [
                  _buildListTile(context, 'Developers', Icons.people_outline, const DevelopersPage(), subtitle: 'Team SALINKAMAY, SLSU'),
                  const Divider(height: 1),
                  _buildListTile(context, 'Terms and Conditions', Icons.description_outlined, const TermsAndConditionsPage()),
                ],
              ),
            ),
            const SizedBox(height: 15),

            // Contact Us Card
            _buildSettingsCard(
              child: _buildListTile(context, 'Contact Us', Icons.contact_support_outlined, const ContactUsPage()),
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
            const Text('Version 1.0\nLast Updated: July 20, 2026', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: Colors.grey)),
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
