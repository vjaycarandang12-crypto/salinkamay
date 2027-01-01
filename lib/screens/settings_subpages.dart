import 'package:flutter/material.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/utils/language_provider.dart';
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
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(25),
              bottomRight: Radius.circular(25),
            ),
          ),
          child: AppBar(
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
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
      title: context.tr('About', 'Tungkol Dito'),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          InfoCard(
            title: context.tr('The Mission & Vision', 'Ang Misyon at Bisyon'),
            content: context.tr('Mission: To empower the deaf and hard-of-hearing community in the Philippines by bridging communication gaps with accessible and accurate AI technology.\nVision: To create a truly inclusive society where sign language is universally understood.', 'Misyon: Bigyang-lakas ang komunidad ng mga bingi at may kapansanan sa pandinig sa Pilipinas sa pamamagitan ng pagtulay sa agwat ng komunikasyon gamit ang abot-kaya at tumpak na AI technology.\nBisyon: Makabuo ng tunay na inklusibong lipunan kung saan nauunawaan ng lahat ang sign language.'),
            icon: Icons.lightbulb_outline,
            actions: const [Icon(Icons.track_changes_rounded, color: Colors.grey, size: 20)],
          ),
          InfoCard(
            title: context.tr('Key Features', 'Mga Pangunahing Feature'),
            content: context.tr('• Real-time FSL to Text/Voice translation from the camera (307 signs)\n• Static signs (letters and numbers 0–9)\n• Motion signs (words, phrases, numbers 10–20, 30–90, J, Z, Ñ)\n• Warning for emergency signs like FIRE, POLICE, AMBULANCE, EARTHQUAKE and HELP\n• Text-to-FSL: type or speak the 307 signs\n• English and Tagalog, with male or female voice\n• Sign list (SIGNS button) with how-to guides, and an App Guide\n• AI recognition works offline on the device', '• Real-time na pagsasalin ng FSL sa Text/Boses mula sa camera (307 sign)\n• Static signs (mga letra at numerong 0–9)\n• Motion signs (mga salita, parirala, numerong 10–20, 30–90, J, Z, Ñ)\n• Babala sa mga emergency na sign gaya ng SUNOG, PULIS, AMBULANSIYA, LINDOL at TULONG\n• Text-to-FSL: i-type o sabihin ang 307 sign\n• English at Tagalog, may boses na lalaki o babae\n• Listahan ng sign (MGA SIGN button) na may gabay kung paano i-sign, at Gabay sa App\n• Gumagana kahit offline ang AI recognition sa device'),
            icon: Icons.featured_play_list_outlined,
          ),
          InfoCard(
            title: context.tr('About the AI Model', 'Tungkol sa AI Model'),
            content: context.tr('SALINKAMAY uses MediaPipe to track your hands and face from the camera, then two AI models read the signs:\n• Static model: recognizes 34 letters and numbers from a single hand pose (O and 0 look the same, so the app asks which one).\n• Motion model: recognizes 273 moving signs from a short clip of hand movement, and where the hands are near the face and body.\nBoth models were trained on FSL data recorded by Team SALINKAMAY.\n\nThe AI can make mistakes, so check important messages.', 'Gumagamit ang SALINKAMAY ng MediaPipe para sundan ang iyong kamay at mukha mula sa camera, at dalawang AI model ang bumabasa ng mga sign:\n• Static model: nakikilala ang 34 letra at numero mula sa isang hand pose (magkapareho ang O at 0, kaya itatanong ng app kung alin).\n• Motion model: nakikilala ang 273 sign na may galaw mula sa maikling clip ng galaw ng kamay, at kung nasaan ang kamay sa mukha at katawan.\nAng dalawang model ay sinanay gamit ang FSL data na nirekord ng Team SALINKAMAY.\n\nMaaaring magkamali ang AI, kaya i-check ang mahahalagang mensahe.'),
            icon: Icons.psychology_outlined,
            actions: const [Icon(Icons.memory_rounded, color: Colors.grey, size: 20)],
          ),
          InfoCard(
            title: context.tr('Technical Information', 'Teknikal na Impormasyon'),
            content: 'Development Framework: Flutter + Kotlin (Android)\nHand and Face Tracking: MediaPipe Hand Landmarker, Face Landmarker\nModels: Dense Neural Network (static), 1D Convolutional Neural Network (motion)\nRuntime: TensorFlow Lite (on-device)\nDataset: Team SALINKAMAY FSL recordings\nVersion: 1.0.0',
            icon: Icons.settings_ethernet,
          ),
          InfoCard(
            title: context.tr('Project & Organization', 'Proyekto at Organisasyon'),
            content: context.tr('A collaborative project by Team SALINKAMAY at the Southern Luzon State University (SLSU).', 'Isang sama-samang proyekto ng Team SALINKAMAY sa Southern Luzon State University (SLSU).'),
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
      title: context.tr('Developers', 'Mga Developer'),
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
          _buildDeveloperCard(context, 'John Lloyd O. Satira', 'Developer / Researcher', 'BSIT CPT SLSU GUMACA', 'assets/images/john lloyd.png', Icons.code_rounded),
          _buildDeveloperCard(context, 'V-jay V. Carandang', 'Developer / Researcher', 'BSIT CPT SLSU GUMACA', 'assets/images/v-jay.png', Icons.touch_app_rounded),
          _buildDeveloperCard(context, 'Ferdinand S. Sunga', 'Developer / Researcher', 'BSIT CPT SLSU GUMACA', 'assets/images/ferdinand.png', Icons.back_hand_rounded),
          const SizedBox(height: 25),
          Text(
            context.tr('Advisers', 'Mga Tagapayo'),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 15),
          _buildAdviserCard(context, 'IAN TITUS F. RAMONES', 'Technical Adviser', 'BSIT CPT Program Chairperson', 'assets/images/ramones.jpg', Icons.engineering_rounded),
          _buildAdviserCard(context, 'IMELDA A. TANGALIN, DPM, Ph.D.', 'Research Adviser', 'SLSU Gumaca Campus Director', 'assets/images/tangalin.jpg', Icons.menu_book_rounded),
          const SizedBox(height: 20),
          Center(child: Text(context.tr('Last updated: January 1, 2027', 'Huling update: January 1, 2027'), style: const TextStyle(color: Colors.grey, fontSize: 12))),
        ],
      ),
    );
  }

  Widget _buildAdviserCard(BuildContext context, String name, String role, String position, String imagePath, IconData roleIcon) {
    const gold = Color(0xFFD4A017);
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade900, Colors.green.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: gold, width: 2),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 5)),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(shape: BoxShape.circle, color: gold),
            child: CircleAvatar(
              radius: 50,
              backgroundColor: Colors.white,
              backgroundImage: AssetImage(imagePath),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(roleIcon, size: 16, color: Colors.white),
                const SizedBox(width: 6),
                Text(role, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            position,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Colors.white70),
          ),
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
                      const Flexible(child: Text('Team SALINKAMAY', style: TextStyle(fontSize: 12, color: Colors.grey))),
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
      title: context.tr('Terms and Conditions', 'Mga Tuntunin at Kundisyon'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('TERMS AND CONDITIONS', 'MGA TUNTUNIN AT KUNDISYON'),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: isDark ? AppTheme.accentBlue : AppTheme.primaryBlue,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr('Effective Date: January 1, 2027\nLast Updated: January 1, 2027', 'Petsa ng Bisa: January 1, 2027\nHuling Update: January 1, 2027'),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            
            TermsSectionCard(
              title: context.tr('1. Acceptance of Terms', '1. Pagtanggap sa mga Tuntunin'),
              content: context.tr('By downloading, installing, accessing, or using SALINKAMAY, you agree to comply with these Terms and Conditions. If you do not agree with any part of these terms, please discontinue using the application.', 'Sa pag-download, pag-install, pag-access, o paggamit ng SALINKAMAY, sumasang-ayon kang sumunod sa mga Tuntunin at Kundisyong ito. Kung hindi ka sang-ayon sa anumang bahagi nito, mangyaring itigil ang paggamit ng application.'),
              icon: Icons.gavel,
            ),
            
            TermsSectionCard(
              title: context.tr('2. About SALINKAMAY', '2. Tungkol sa SALINKAMAY'),
              content: context.tr('SALINKAMAY is an AI-powered Filipino Sign Language (FSL) Translator developed by students of Southern Luzon State University (SLSU) for educational, research, and communication purposes.\n\nThe application provides:\n\n• Real-time FSL recognition using the device camera\n• Text-to-FSL translation with an avatar, in English or Tagalog\n• A warning when an emergency sign is detected\n• A sign list and in-app guides\n• Offline, on-device AI recognition', 'Ang SALINKAMAY ay isang AI-powered na Filipino Sign Language (FSL) Translator na binuo ng mga mag-aaral ng Southern Luzon State University (SLSU) para sa edukasyon, pananaliksik, at komunikasyon.\n\nIbinibigay ng application ang:\n\n• Real-time na pagkilala ng FSL gamit ang camera ng device\n• Text-to-FSL na pagsasalin gamit ang avatar, sa English o Tagalog\n• Babala kapag may na-detect na emergency na sign\n• Sign list at mga gabay sa app\n• Offline na AI recognition sa mismong device'),
              icon: Icons.info_outline,
            ),
            
            TermsSectionCard(
              title: context.tr('3. Eligibility', '3. Sino ang Maaaring Gumamit'),
              content: context.tr('You may use SALINKAMAY if you:\n\n• Are at least 13 years old or have parental guidance.\n• Agree to comply with these Terms.\n• Use the application only for lawful purposes.', 'Maaari mong gamitin ang SALINKAMAY kung ikaw ay:\n\n• Hindi bababa sa 13 taong gulang o may gabay ng magulang.\n• Sumasang-ayon na sumunod sa mga Tuntuning ito.\n• Gagamit ng application para lamang sa mga legal na layunin.'),
              icon: Icons.person,
            ),
            
            TermsSectionCard(
              title: context.tr('4. User Responsibilities', '4. Mga Responsibilidad ng User'),
              content: context.tr('Users agree to:\n\n• Use the application responsibly.\n• Not misuse or hack the application.\n• Not reverse engineer or modify the software.\n• Respect other users.\n• Report bugs responsibly.', 'Sumasang-ayon ang mga user na:\n\n• Gamitin nang responsable ang application.\n• Hindi aabusuhin o iha-hack ang application.\n• Hindi ire-reverse engineer o babaguhin ang software.\n• Igagalang ang ibang mga user.\n• Mag-uulat ng mga bug nang responsable.'),
              icon: Icons.assignment_turned_in,
            ),
            
            TermsSectionCard(
              title: context.tr('5. Intellectual Property', '5. Intellectual Property'),
              content: context.tr('All software, source code, AI models, designs, graphics, logos, documentation, and application assets belong to Team SALINKAMAY and Southern Luzon State University unless otherwise stated.\n\nNo part of the application may be copied, distributed, reproduced, or modified without written permission.', 'Ang lahat ng software, source code, AI model, disenyo, graphics, logo, dokumentasyon, at asset ng application ay pag-aari ng Team SALINKAMAY at ng Southern Luzon State University maliban kung iba ang nakasaad.\n\nWalang bahagi ng application ang maaaring kopyahin, ipamahagi, i-reproduce, o baguhin nang walang nakasulat na pahintulot.'),
              icon: Icons.copyright,
            ),
            
            TermsSectionCard(
              title: context.tr('6. Privacy', '6. Privacy'),
              content: context.tr('SALINKAMAY respects your privacy.\n\nThe application:\n\n• Does not collect unnecessary personal information.\n• Processes translations locally whenever possible.\n• Does not sell user information.\n• Uses the camera for sign recognition and the microphone for voice typing only when you use those features.\n• Stores only required preferences.', 'Iginagalang ng SALINKAMAY ang iyong privacy.\n\nAng application ay:\n\n• Hindi nangongolekta ng hindi kailangang personal na impormasyon.\n• Pinoproseso ang mga pagsasalin sa mismong device hangga\'t maaari.\n• Hindi nagbebenta ng impormasyon ng user.\n• Ginagamit ang camera para sa pagkilala ng sign at ang mikropono para sa voice typing, kapag ginamit mo lang ang mga feature na iyon.\n• Nag-iimbak lamang ng mga kinakailangang setting.'),
              icon: Icons.privacy_tip,
            ),
            
            TermsSectionCard(
              title: context.tr('7. AI Translation Disclaimer', '7. Paalala Tungkol sa AI Translation'),
              content: context.tr('SALINKAMAY uses Artificial Intelligence to recognize Filipino Sign Language.\n\nAlthough every effort has been made to improve accuracy, translations may not always be 100% correct.\n\nUsers should verify important communications when necessary.\n\nThe application must not be used as a replacement for professional interpreters in medical, legal, emergency, or life-critical situations.', 'Gumagamit ang SALINKAMAY ng Artificial Intelligence para makilala ang Filipino Sign Language.\n\nBagama\'t ginagawa ang lahat para mapabuti ang katumpakan, maaaring hindi palaging 100% tama ang mga pagsasalin.\n\nDapat i-verify ng mga user ang mahahalagang komunikasyon kung kinakailangan.\n\nHindi dapat gamitin ang application bilang kapalit ng mga propesyonal na interpreter sa mga sitwasyong medikal, legal, emergency, o may kinalaman sa buhay.'),
              icon: Icons.psychology,
            ),
            
            TermsSectionCard(
              title: context.tr('8. Limitation of Liability', '8. Limitasyon ng Pananagutan'),
              content: context.tr('Team SALINKAMAY and Southern Luzon State University shall not be liable for:\n\n• Incorrect translations\n• Data loss\n• Device incompatibility\n• Application interruptions\n• Damages resulting from misuse\n\nUse of this application is at your own risk.', 'Ang Team SALINKAMAY at ang Southern Luzon State University ay hindi mananagot para sa:\n\n• Maling pagsasalin\n• Pagkawala ng data\n• Hindi pagkakatugma sa device\n• Pagkaantala ng application\n• Pinsalang dulot ng maling paggamit\n\nAng paggamit ng application na ito ay sa iyong sariling panganib.'),
              icon: Icons.warning_amber,
            ),
            
            TermsSectionCard(
              title: context.tr('9. Updates', '9. Mga Update'),
              content: context.tr('These Terms and Conditions may be updated periodically.\n\nContinued use of SALINKAMAY after updates means you accept the revised Terms.', 'Maaaring i-update paminsan-minsan ang mga Tuntunin at Kundisyong ito.\n\nAng patuloy na paggamit ng SALINKAMAY pagkatapos ng mga update ay nangangahulugang tinatanggap mo ang binagong Tuntunin.'),
              icon: Icons.system_update,
            ),
            
            TermsSectionCard(
              title: context.tr('10. Termination', '10. Pagtatapos ng Access'),
              content: context.tr('We reserve the right to suspend or terminate access if these Terms and Conditions are violated.', 'May karapatan kaming suspindihin o tapusin ang access kung malalabag ang mga Tuntunin at Kundisyong ito.'),
              icon: Icons.block,
            ),
            
            TermsSectionCard(
              title: context.tr('11. Governing Law', '11. Batas na Sumasaklaw'),
              content: context.tr('These Terms and Conditions are governed by the laws of the Republic of the Philippines.', 'Ang mga Tuntunin at Kundisyong ito ay sakop ng mga batas ng Republika ng Pilipinas.'),
              icon: Icons.balance,
            ),
            
            TermsSectionCard(
              title: context.tr('12. Contact Information', '12. Impormasyon sa Pakikipag-ugnayan'),
              content: context.tr('For questions regarding these Terms and Conditions, contact:\n\nTeam SALINKAMAY\nSouthern Luzon State University – Gumaca Campus\n\nEmail: salinkamay@gmail.com\nPhone: +63 950 343 1696', 'Para sa mga tanong tungkol sa mga Tuntunin at Kundisyong ito, makipag-ugnayan sa:\n\nTeam SALINKAMAY\nSouthern Luzon State University – Gumaca Campus\n\nEmail: salinkamay@gmail.com\nTelepono: +63 950 343 1696'),
              icon: Icons.contact_mail,
            ),
            
            TermsSectionCard(
              title: context.tr('13. Acknowledgment', '13. Pagkilala'),
              content: context.tr('By using SALINKAMAY, you acknowledge that you have read, understood, and agreed to these Terms and Conditions.\n\nYou also understand that SALINKAMAY is an educational AI-assisted Filipino Sign Language translator and should not replace professional interpreters in critical situations.', 'Sa paggamit ng SALINKAMAY, kinikilala mong nabasa, naunawaan, at sinang-ayunan mo ang mga Tuntunin at Kundisyong ito.\n\nNauunawaan mo rin na ang SALINKAMAY ay isang pang-edukasyong AI-assisted na Filipino Sign Language translator at hindi dapat ipalit sa mga propesyonal na interpreter sa mga kritikal na sitwasyon.'),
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
      title: context.tr('Contact Us', 'Makipag-ugnayan sa Amin'),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          _buildContactCard(
            context,
            context.tr('Primary Contacts', 'Pangunahing Contact'),
            [
              '${context.tr('Phone', 'Telepono')}: +63 950 343 1696',
              '${context.tr('Phone', 'Telepono')}: +63 976 674 7902',
              'Email: salinkamay@gmail.com',
            ],
            icon: Icons.contact_phone,
          ),
          _buildContactCard(
            context,
            context.tr('Our Location', 'Aming Lokasyon'),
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
            context.tr('Connect with Us', 'Kumonekta sa Amin'),
            ['SALINKAMAY Official', context.tr('Like and Follow', 'I-like at i-follow')],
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
                Expanded(
                  child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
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
