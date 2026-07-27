import 'package:flutter/material.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/widgets/info_card.dart';

class SettingsSubPageScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  const SettingsSubPageScaffold({super.key, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(80),
        child: Container(
          decoration: BoxDecoration(
            gradient: isDark ? AppTheme.darkGradient : AppTheme.blueGradient,
          ),
          child: AppBar(
            title: Text(title),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
      ),
      body: body,
    );
  }
}

class TermsSectionCard extends StatelessWidget {
  final String title;
  final String content;
  final IconData icon;

  const TermsSectionCard({
    super.key,
    required this.title,
    required this.content,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[800] : AppTheme.lightBlue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: isDark ? AppTheme.accentBlue : AppTheme.primaryBlue, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.accentBlue : AppTheme.primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: Divider(height: 1),
            ),
            Text(
              content,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsSubPageScaffold(
      title: 'About',
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          InfoCard(
            title: 'The Mission & Vision',
            content: 'Mission: To empower the deaf and hard-of-hearing community in the Philippines by bridging communication gaps with accessible and accurate AI technology.\nVision: To create a truly inclusive society where sign language is universally understood.',
            icon: Icons.lightbulb_outline,
            actions: const [Icon(Icons.track_changes_rounded, color: Colors.grey, size: 20)],
          ),
          InfoCard(
            title: 'Key Features',
            content: '• Real-time FSL to Text/Voice Translation\n• Text-to-FSL Conversion',
            icon: Icons.featured_play_list_outlined,
          ),
          InfoCard(
            title: 'About the AI Model',
            content: 'Powered by a state-of-the-art Deep Neural Network, fine-tuned specifically on Filipino Sign Language data for high precision.',
            icon: Icons.psychology_outlined,
            actions: const [Icon(Icons.memory_rounded, color: Colors.grey, size: 20)],
          ),
          InfoCard(
            title: 'Technical Information',
            content: 'Development Framework: Flutter\nModel Type: Convolutional Neural Network\nDatasets: FSL Corpus\nVersion: 1.0',
            icon: Icons.settings_ethernet,
          ),
          InfoCard(
            title: 'Project & Organization',
            content: 'A collaborative project by Team SALINKAMAY at the Southern Luzon State University (SLSU).',
            icon: Icons.business_outlined,
            actions: [
              Image.asset('assets/images/logo2.png', width: 40, height: 40),
            ],
          ),
        ],
      ),
    );
  }

}

class DevelopersPage extends StatelessWidget {
  const DevelopersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SettingsSubPageScaffold(
      title: 'Developers',
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          Text(
            'Development Team',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 15),
          _buildDeveloperCard(context, 'John Lloyd Satira', 'Lead Developer', 'BSIT CPT SLSU GUMACA', 'assets/images/john lloyd.png', Icons.code_rounded),
          _buildDeveloperCard(context, 'V-jay Carandang', 'Developer, UI/UX Support', 'BSIT CPT SLSU GUMACA', 'assets/images/v-jay.png', Icons.touch_app_rounded),
          _buildDeveloperCard(context, 'Ferdinand Sunga', 'Developer, FSL Support', 'BSIT CPT SLSU GUMACA', 'assets/images/ferdinand.png', Icons.back_hand_rounded),
          const SizedBox(height: 20),
          const Center(child: Text('Last updated: July 20, 2026', style: TextStyle(color: Colors.grey, fontSize: 12))),
        ],
      ),
    );
  }

  Widget _buildDeveloperCard(BuildContext context, String name, String role, String school, String imagePath, IconData roleIcon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(15.0),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.green.shade800, width: 2),
              ),
              child: CircleAvatar(
                radius: 35,
                backgroundColor: isDark ? Colors.grey[800] : AppTheme.lightBlue,
                backgroundImage: AssetImage(imagePath),
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.school, size: 14, color: Colors.green),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          school,
                          style: const TextStyle(fontSize: 11, color: Colors.green),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 10),
                  Row(
                    children: [
                      Icon(roleIcon, size: 16, color: Colors.grey),
                      const SizedBox(width: 5),
                      const Text('Team SALINKAMAY', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                  Text(
                    role,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.accentBlue : Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TermsAndConditionsPage extends StatelessWidget {
  const TermsAndConditionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SettingsSubPageScaffold(
      title: 'Terms and Conditions',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TERMS AND CONDITIONS',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: isDark ? AppTheme.accentBlue : AppTheme.primaryBlue,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Effective Date: July 20, 2026\nLast Updated: July 20, 2026',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            
            const TermsSectionCard(
              title: '1. Acceptance of Terms',
              content: 'By downloading, installing, accessing, or using SALINKAMAY, you agree to comply with these Terms and Conditions. If you do not agree with any part of these terms, please discontinue using the application.',
              icon: Icons.gavel,
            ),
            
            const TermsSectionCard(
              title: '2. About SALINKAMAY',
              content: 'SALINKAMAY is an AI-powered Filipino Sign Language (FSL) Translator developed by students of Southern Luzon State University (SLSU) for educational, research, and communication purposes.\n\nThe application provides:\n\n• Real-time FSL recognition using the device camera\n• Text-to-FSL translation\n• Educational learning resources\n• Offline AI translation features (where applicable)',
              icon: Icons.info_outline,
            ),
            
            const TermsSectionCard(
              title: '3. Eligibility',
              content: 'You may use SALINKAMAY if you:\n\n• Are at least 13 years old or have parental guidance.\n• Agree to comply with these Terms.\n• Use the application only for lawful purposes.',
              icon: Icons.person,
            ),
            
            const TermsSectionCard(
              title: '4. User Responsibilities',
              content: 'Users agree to:\n\n• Use the application responsibly.\n• Not misuse or hack the application.\n• Not reverse engineer or modify the software.\n• Respect other users.\n• Report bugs responsibly.',
              icon: Icons.assignment_turned_in,
            ),
            
            const TermsSectionCard(
              title: '5. Intellectual Property',
              content: 'All software, source code, AI models, designs, graphics, logos, documentation, and application assets belong to Team SALINKAMAY and Southern Luzon State University unless otherwise stated.\n\nNo part of the application may be copied, distributed, reproduced, or modified without written permission.',
              icon: Icons.copyright,
            ),
            
            const TermsSectionCard(
              title: '6. Privacy',
              content: 'SALINKAMAY respects your privacy.\n\nThe application:\n\n• Does not collect unnecessary personal information.\n• Processes translations locally whenever possible.\n• Does not sell user information.\n• Stores only required preferences.',
              icon: Icons.privacy_tip,
            ),
            
            const TermsSectionCard(
              title: '7. AI Translation Disclaimer',
              content: 'SALINKAMAY uses Artificial Intelligence to recognize Filipino Sign Language.\n\nAlthough every effort has been made to improve accuracy, translations may not always be 100% correct.\n\nUsers should verify important communications when necessary.\n\nThe application must not be used as a replacement for professional interpreters in medical, legal, emergency, or life-critical situations.',
              icon: Icons.psychology,
            ),
            
            const TermsSectionCard(
              title: '8. Limitation of Liability',
              content: 'Team SALINKAMAY and Southern Luzon State University shall not be liable for:\n\n• Incorrect translations\n• Data loss\n• Device incompatibility\n• Application interruptions\n• Damages resulting from misuse\n\nUse of this application is at your own risk.',
              icon: Icons.warning_amber,
            ),
            
            const TermsSectionCard(
              title: '9. Updates',
              content: 'These Terms and Conditions may be updated periodically.\n\nContinued use of SALINKAMAY after updates means you accept the revised Terms.',
              icon: Icons.system_update,
            ),
            
            const TermsSectionCard(
              title: '10. Termination',
              content: 'We reserve the right to suspend or terminate access if these Terms and Conditions are violated.',
              icon: Icons.block,
            ),
            
            const TermsSectionCard(
              title: '11. Governing Law',
              content: 'These Terms and Conditions are governed by the laws of the Republic of the Philippines.',
              icon: Icons.balance,
            ),
            
            const TermsSectionCard(
              title: '12. Contact Information',
              content: 'For questions regarding these Terms and Conditions, contact:\n\nTeam SALINKAMAY\nSouthern Luzon State University – Gumaca Campus\n\nEmail: salinkamay@gmail.com\nPhone: +63 950 343 1696',
              icon: Icons.contact_mail,
            ),
            
            const TermsSectionCard(
              title: '13. Acknowledgment',
              content: 'By using SALINKAMAY, you acknowledge that you have read, understood, and agreed to these Terms and Conditions.\n\nYou also understand that SALINKAMAY is an educational AI-assisted Filipino Sign Language translator and should not replace professional interpreters in critical situations.',
              icon: Icons.check_circle,
            ),
            
            const SizedBox(height: 20),
            Center(
              child: Text(
                '© 2026 SALINKAMAY - SLSU Gumaca',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class ContactUsPage extends StatelessWidget {
  const ContactUsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsSubPageScaffold(
      title: 'Contact Us',
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          _buildContactCard(
            context,
            'Primary Contacts',
            [
              'Phone: +63 950 343 1696',
              'Phone: +63 976 674 7902',
              'Email: salinkamay@gmail.com',
            ],
            icon: Icons.contact_phone,
          ),
          _buildContactCard(
            context,
            'Our Location',
            [
              'Southern Luzon State University',
              'Gumaca Campus',
              'Tabing Dagat Gumaca, Quezon',
            ],
            icon: Icons.location_on,
            extra: Container(
              height: 180,
              width: double.infinity,
              margin: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Image.asset(
                  'assets/images/ab4ea519-f455-4b94-93bc-95f826ad5e51.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey.shade300,
                      child: const Center(
                        child: Icon(Icons.map_outlined, size: 50, color: Colors.grey),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          _buildContactCard(
            context,
            'Connect with Us',
            ['SALINKAMAY Official', 'Like and Follow'],
            icon: Icons.facebook,
          ),
          const SizedBox(height: 30),
          const Center(child: Text('© 2026 SALINKAMAY Development Team.', style: TextStyle(fontSize: 12, color: Colors.grey))),
        ],
      ),
    );
  }

  Widget _buildContactCard(BuildContext context, String title, List<String> details, {required IconData icon, Widget? extra}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(15.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: isDark ? AppTheme.accentBlue : AppTheme.primaryBlue),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ],
            ),
            const Divider(),
            ...details.map((d) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                d,
                style: TextStyle(color: isDark ? Colors.white70 : Colors.black87),
              ),
            )),
            if (extra != null) extra,
          ],
        ),
      ),
    );
  }
}
