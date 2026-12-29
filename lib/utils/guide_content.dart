import 'package:flutter/material.dart';

/// Text in English and Tagalog.
class Bi {
  final String en;
  final String tl;
  const Bi(this.en, this.tl);
  String of(bool isTagalog) => isTagalog ? tl : en;
}

/// One button / feature explained on a guide page.
/// Shows [icon], or [badge] text (for buttons that show text like "S/M").
class GuideItem {
  final IconData? icon;
  final String? badge;
  final Bi title;
  final Bi body;
  const GuideItem({this.icon, this.badge, required this.title, required this.body});
}

class GuidePage {
  final Bi title;
  final Bi? intro;
  final List<GuideItem> items;
  const GuidePage({required this.title, this.intro, this.items = const []});
}

class GuideSection {
  final String id;
  final IconData icon;
  final Bi title;
  final Bi subtitle;
  final List<GuidePage> pages;
  const GuideSection({
    required this.id,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.pages,
  });
}

const List<GuideSection> guideSections = [
  // ───────────────────────────── Welcome
  GuideSection(
    id: 'welcome',
    icon: Icons.waving_hand_rounded,
    title: Bi('Welcome', 'Maligayang Pagdating'),
    subtitle: Bi('What SALINKAMAY can do', 'Ano ang kayang gawin ng SALINKAMAY'),
    pages: [
      GuidePage(
        title: Bi('Welcome to SALINKAMAY', 'Maligayang pagdating sa SALINKAMAY'),
        intro: Bi(
          'SALINKAMAY translates Filipino Sign Language (FSL) into text and voice, and shows FSL signs for the words you type.',
          'Isinasalin ng SALINKAMAY ang Filipino Sign Language (FSL) sa text at boses, at ipinapakita ang FSL sign ng mga salitang tina-type mo.',
        ),
        items: [
          GuideItem(
            icon: Icons.camera_alt_rounded,
            title: Bi('Camera Translator', 'Camera Translator'),
            body: Bi(
              'Sign in front of the camera. The app reads your hands and shows the words.',
              'Mag-sign sa harap ng camera. Babasahin ng app ang iyong kamay at ipapakita ang mga salita.',
            ),
          ),
          GuideItem(
            icon: Icons.sign_language_rounded,
            title: Bi('Text to FSL', 'Text to FSL'),
            body: Bi(
              'Type or speak a sentence. The app plays the FSL sign videos for it.',
              'Mag-type o magsalita ng pangungusap. Ipe-play ng app ang mga FSL sign video nito.',
            ),
          ),
          GuideItem(
            icon: Icons.sign_language_rounded,
            title: Bi('Sign List', 'Listahan ng Sign'),
            body: Bi(
              'See every sign the app knows and learn how to do each one.',
              'Tingnan ang lahat ng sign na alam ng app at alamin kung paano gawin ang bawat isa.',
            ),
          ),
          GuideItem(
            icon: Icons.verified_user_rounded,
            title: Bi('Permissions', 'Mga Pahintulot'),
            body: Bi(
              'Allow Camera (for translating) and Microphone (for voice typing) when the app asks.',
              'Payagan ang Camera (para sa pagsasalin) at Microphone (para sa voice typing) kapag nagtanong ang app.',
            ),
          ),
        ],
      ),
    ],
  ),

  // ───────────────────────────── Home
  GuideSection(
    id: 'home',
    icon: Icons.home_rounded,
    title: Bi('Home Screen', 'Home Screen'),
    subtitle: Bi('Main menu and bottom bar', 'Pangunahing menu at bottom bar'),
    pages: [
      GuidePage(
        title: Bi('Home Screen', 'Home Screen'),
        intro: Bi(
          'The Home screen is where you start. Tap a card to open a feature.',
          'Dito ka magsisimula. I-tap ang isang card para buksan ang feature.',
        ),
        items: [
          GuideItem(
            icon: Icons.camera_alt_rounded,
            title: Bi('Camera Translator card', 'Camera Translator card'),
            body: Bi('Opens the camera to translate your signs.', 'Binubuksan ang camera para isalin ang iyong mga sign.'),
          ),
          GuideItem(
            icon: Icons.sign_language_rounded,
            title: Bi('Text to FSL card', 'Text to FSL card'),
            body: Bi('Opens the screen that turns text into FSL signs.', 'Binubuksan ang screen na ginagawang FSL sign ang text.'),
          ),
          GuideItem(
            icon: Icons.settings_rounded,
            title: Bi('Settings card', 'Settings card'),
            body: Bi('Change theme, language, voice, and open this guide again.', 'Palitan ang tema, wika, boses, at buksan muli ang gabay na ito.'),
          ),
        ],
      ),
      GuidePage(
        title: Bi('Bottom Bar', 'Bottom Bar'),
        intro: Bi(
          'The bar at the bottom lets you jump between screens anytime.',
          'Gamit ang bar sa ibaba, makakalipat ka sa ibang screen kahit kailan.',
        ),
        items: [
          GuideItem(icon: Icons.home_rounded, title: Bi('Home', 'Home'), body: Bi('Go back to the Home screen.', 'Bumalik sa Home screen.')),
          GuideItem(icon: Icons.camera_alt_rounded, title: Bi('Camera', 'Camera'), body: Bi('Open the Camera Translator.', 'Buksan ang Camera Translator.')),
          GuideItem(icon: Icons.forum_rounded, title: Bi('FSL', 'FSL'), body: Bi('Open Text to FSL.', 'Buksan ang Text to FSL.')),
          GuideItem(icon: Icons.settings_rounded, title: Bi('Settings', 'Settings'), body: Bi('Open Settings.', 'Buksan ang Settings.')),
        ],
      ),
    ],
  ),

  // ───────────────────────────── Camera Translator
  GuideSection(
    id: 'camera',
    icon: Icons.camera_alt_rounded,
    title: Bi('Camera Translator', 'Camera Translator'),
    subtitle: Bi('Translate signs to text and voice', 'Isalin ang sign sa text at boses'),
    pages: [
      GuidePage(
        title: Bi('Top Bar', 'Itaas na Bar'),
        intro: Bi(
          'Point the camera at yourself and sign. The words appear below the camera.',
          'Itapat ang camera sa sarili at mag-sign. Lalabas ang mga salita sa ilalim ng camera.',
        ),
        items: [
          GuideItem(icon: Icons.arrow_back_ios_new_rounded, title: Bi('Back', 'Bumalik'), body: Bi('Close the translator.', 'Isara ang translator.')),
          GuideItem(
            icon: Icons.volume_up_rounded,
            title: Bi('Auto-speak', 'Auto-speak'),
            body: Bi('When on, the app says each sign out loud as soon as it is detected. Tap to turn on/off.', 'Kapag naka-on, sinasabi agad ng app ang bawat sign na nakikita. I-tap para i-on/i-off.'),
          ),
          GuideItem(
            icon: Icons.sign_language_rounded,
            title: Bi('Sign List', 'Listahan ng Sign'),
            body: Bi('Tap the white SIGNS button to see all signs the app can detect.', 'I-tap ang puting MGA SIGN button para makita ang lahat ng sign na nade-detect ng app.'),
          ),
        ],
      ),
      GuidePage(
        title: Bi('Camera Buttons', 'Mga Button ng Camera'),
        intro: Bi('These buttons are on the right side of the camera.', 'Nasa kanang bahagi ng camera ang mga button na ito.'),
        items: [
          GuideItem(icon: Icons.flash_on, title: Bi('Flash', 'Flash'), body: Bi('Tap to turn the light on/off. Use it in dark places. If your phone has no front flash, the screen turns bright white to light your face. Press and hold to choose Flash, Screen light, or both.', 'I-tap para i-on/i-off ang ilaw. Gamitin sa madilim na lugar. Kung walang front flash ang phone, magiging maliwanag na puti ang screen para mailawan ang mukha mo. Pindutin nang matagal para pumili ng Flash, Ilaw ng screen, o pareho.')),
          GuideItem(
            icon: Icons.visibility,
            title: Bi('Eye (Tracking lines)', 'Mata (Tracking lines)'),
            body: Bi('Tap to show/hide the lines drawn on your hands. Press and hold to choose Hand or Face lines.', 'I-tap para ipakita/itago ang mga linya sa iyong kamay. Pindutin nang matagal para pumili ng linya sa Kamay o Mukha.'),
          ),
          GuideItem(
            icon: Icons.videocam_rounded,
            title: Bi('Camera On/Off', 'Camera On/Off'),
            body: Bi('Pauses or resumes the camera. The other buttons work only while the camera is on.', 'Ihinto o ituloy ang camera. Gumagana lang ang ibang button kapag naka-on ang camera.'),
          ),
          GuideItem(
            badge: 'S/M',
            title: Bi('Detection Mode', 'Paraan ng Pagkilala'),
            body: Bi(
              'Tap to switch: S/M = hand shapes and moving signs, S = hand shapes only (letters, numbers), M = moving signs only. Press and hold to see the list.',
              'I-tap para magpalit: S/M = hand shape at sign na may galaw, S = hand shape lang (letra, numero), M = sign na may galaw lang. Pindutin nang matagal para makita ang listahan.',
            ),
          ),
        ],
      ),
      GuidePage(
        title: Bi('On the Camera', 'Sa Camera'),
        items: [
          GuideItem(
            icon: Icons.back_hand_rounded,
            title: Bi('Hand detected', 'May nakitang kamay'),
            body: Bi('Shows if the app can see your hand. If it says "No hand detected", move your hand into view.', 'Ipinapakita kung nakikita ng app ang kamay mo. Kung "Walang nakitang kamay", ilagay ang kamay sa harap ng camera.'),
          ),
          GuideItem(
            icon: Icons.face_rounded,
            title: Bi('Face expression', 'Ekspresyon ng mukha'),
            body: Bi('Shows the facial expression the app sees. Expressions are part of FSL.', 'Ipinapakita ang ekspresyon ng mukha na nakikita ng app. Bahagi ng FSL ang ekspresyon.'),
          ),
          GuideItem(
            icon: Icons.check_circle_rounded,
            title: Bi('Pop-up messages', 'Mga pop-up na mensahe'),
            body: Bi('Green = sign accepted. Orange = sign not sure or not recognized, try again. Blue = mode changed.', 'Berde = tinanggap ang sign. Orange = hindi sigurado o hindi nakilala, ulitin. Asul = napalitan ang mode.'),
          ),
          GuideItem(
            icon: Icons.warning_amber_rounded,
            title: Bi('Emergency signs', 'Mga emergency na sign'),
            body: Bi(
              'Emergency signs (like FIRE, POLICE, EARTHQUAKE, HELP) show a red warning and a red word. If the app is not sure, an orange "Possible emergency sign" box appears: ask the person to sign again, or tap Add it if you are sure.',
              'Ang mga emergency na sign (gaya ng SUNOG, PULIS, LINDOL, TULONG) ay may pulang babala at pulang salita. Kung hindi sigurado ang app, lalabas ang orange na "Posibleng emergency na sign": ipaulit ang sign, o i-tap ang Idagdag kung sigurado ka.',
            ),
          ),
          GuideItem(
            icon: Icons.touch_app_rounded,
            title: Bi('Select Sign', 'Pumili ng Sign'),
            body: Bi('Some signs look alike. When this box appears, tap the sign you meant.', 'May mga sign na magkamukha. Kapag lumabas ito, i-tap ang sign na ibig mong sabihin.'),
          ),
        ],
      ),
      GuidePage(
        title: Bi('Detected Sign & Words', 'Na-detect na Sign at mga Salita'),
        items: [
          GuideItem(
            icon: Icons.sign_language_rounded,
            title: Bi('Detected Sign', 'Na-detect na Sign'),
            body: Bi('The sign the app sees right now. Hold the sign steady to add it to the words.', 'Ang sign na nakikita ng app ngayon. Hawakan nang steady ang sign para maidagdag sa mga salita.'),
          ),
          GuideItem(
            icon: Icons.info_rounded,
            title: Bi('AI note', 'Paalala sa AI'),
            body: Bi('The app uses AI and can make mistakes. Check important messages.', 'Gumagamit ng AI ang app at maaaring magkamali. I-check ang mahahalagang mensahe.'),
          ),
          GuideItem(
            icon: Icons.chat_bubble_outline_rounded,
            title: Bi('Recognized Words', 'Mga Nakilalang Salita'),
            body: Bi('Your sentence so far. Tap a word to remove it.', 'Ang iyong pangungusap. I-tap ang salita para alisin ito.'),
          ),
          GuideItem(icon: Icons.copy_rounded, title: Bi('Copy', 'Kopyahin'), body: Bi('Copies the words so you can paste them in other apps.', 'Kinokopya ang mga salita para mai-paste sa ibang app.')),
          GuideItem(icon: Icons.volume_up, title: Bi('Speak / Stop', 'Bigkasin / Ihinto'), body: Bi('Reads the words out loud. Tap again to stop.', 'Binabasa nang malakas ang mga salita. I-tap ulit para ihinto.')),
          GuideItem(icon: Icons.space_bar, title: Bi('Space', 'Espasyo'), body: Bi('Adds a space between words.', 'Nagdadagdag ng espasyo sa pagitan ng mga salita.')),
          GuideItem(
            icon: Icons.backspace_outlined,
            title: Bi('Delete', 'Burahin'),
            body: Bi('Removes the last word. Press and hold to clear everything.', 'Binubura ang huling salita. Pindutin nang matagal para burahin lahat.'),
          ),
        ],
      ),
      GuidePage(
        title: Bi('Tips for Better Detection', 'Mga Tip para Mas Tumpak'),
        items: [
          GuideItem(icon: Icons.wb_sunny_rounded, title: Bi('Good light', 'Maliwanag'), body: Bi('Sign in a bright place. Avoid strong light behind you.', 'Mag-sign sa maliwanag na lugar. Iwasan ang malakas na ilaw sa likod mo.')),
          GuideItem(icon: Icons.crop_free_rounded, title: Bi('Whole hand in view', 'Buong kamay sa camera'), body: Bi('Keep your hands and face inside the camera box, about an arm\'s length away.', 'Panatilihin ang kamay at mukha sa loob ng camera, mga isang braso ang layo.')),
          GuideItem(icon: Icons.pan_tool_rounded, title: Bi('Hand shapes: hold still', 'Hand shape: huwag gumalaw'), body: Bi('For letters and numbers, hold the shape still for a moment.', 'Para sa letra at numero, hawakan muna nang hindi gumagalaw ang hugis.')),
          GuideItem(icon: Icons.gesture_rounded, title: Bi('Moving signs: start, move, stop', 'Sign na may galaw: simula, galaw, tigil'), body: Bi('Start with your hands still, do the full motion, then stop. Do one sign at a time.', 'Magsimula nang hindi gumagalaw, gawin ang buong galaw, saka tumigil. Isang sign lang bawat beses.')),
          GuideItem(icon: Icons.wallpaper_rounded, title: Bi('Plain background', 'Simpleng background'), body: Bi('A plain wall behind you helps the app see your hands.', 'Mas nakikita ng app ang kamay mo kung simpleng pader ang nasa likod.')),
        ],
      ),
    ],
  ),

  // ───────────────────────────── Text to FSL
  GuideSection(
    id: 'text_to_fsl',
    icon: Icons.sign_language_rounded,
    title: Bi('Text to FSL', 'Text to FSL'),
    subtitle: Bi('Turn text or voice into signs', 'Gawing sign ang text o boses'),
    pages: [
      GuidePage(
        title: Bi('Typing and Voice', 'Pag-type at Boses'),
        intro: Bi(
          'Type a word or sentence, and the app plays the FSL sign videos one by one.',
          'Mag-type ng salita o pangungusap, at ipe-play ng app ang mga FSL sign video isa-isa.',
        ),
        items: [
          GuideItem(icon: Icons.keyboard_rounded, title: Bi('Text box', 'Text box'), body: Bi('Type here, then press Done on the keyboard to play the signs.', 'Mag-type dito, saka pindutin ang Done sa keyboard para i-play ang mga sign.')),
          GuideItem(icon: Icons.mic_rounded, title: Bi('Microphone', 'Mikropono'), body: Bi('Tap and speak. Your words are typed for you. Tap stop when done.', 'I-tap at magsalita. Ita-type ang iyong mga salita. I-tap ang stop kapag tapos na.')),
          GuideItem(
            icon: Icons.spellcheck_rounded,
            title: Bi('Fingerspelling', 'Fingerspelling'),
            body: Bi('If a word has no sign video, it is spelled letter by letter.', 'Kung walang sign video ang salita, ini-spell ito letra por letra.'),
          ),
        ],
      ),
      GuidePage(
        title: Bi('Buttons', 'Mga Button'),
        items: [
          GuideItem(icon: Icons.volume_up_rounded, title: Bi('Speaker', 'Speaker'), body: Bi('Turns the voice on/off while signs are playing.', 'Ini-on/off ang boses habang nagpe-play ang mga sign.')),
          GuideItem(icon: Icons.sign_language_rounded, title: Bi('Sign List', 'Listahan ng Sign'), body: Bi('Tap the white SIGNS button to browse all signs, then tap play to watch one.', 'I-tap ang puting MGA SIGN button para tingnan ang lahat ng sign at i-tap ang play para panoorin.')),
          GuideItem(badge: '2x', title: Bi('Playback speed', 'Bilis ng play'), body: Bi('Starts at 2x. Tap to change it: 3x, 0.5x, 1x, 1.25x, 1.5x.', 'Nagsisimula sa 2x. I-tap para palitan: 3x, 0.5x, 1x, 1.25x, 1.5x.')),
          GuideItem(icon: Icons.replay_rounded, title: Bi('Replay', 'Ulitin'), body: Bi('Plays the last sentence again.', 'I-play ulit ang huling pangungusap.')),
          GuideItem(
            icon: Icons.translate_rounded,
            title: Bi('Language', 'Wika'),
            body: Bi('You can type English or Tagalog words. The voice and microphone follow the Language in Settings.', 'Puwedeng mag-type ng English o Tagalog. Ang boses at mikropono ay sumusunod sa Wika sa Settings.'),
          ),
        ],
      ),
    ],
  ),

  // ───────────────────────────── Sign List
  GuideSection(
    id: 'signs',
    icon: Icons.sign_language_rounded,
    title: Bi('Sign List & How to Sign', 'Listahan ng Sign at Paano Mag-sign'),
    subtitle: Bi('Find and learn signs', 'Maghanap at matuto ng sign'),
    pages: [
      GuidePage(
        title: Bi('Sign List', 'Listahan ng Sign'),
        intro: Bi(
          'Open it with the white SIGNS button at the top of Camera Translator or Text to FSL.',
          'Buksan gamit ang puting MGA SIGN button sa itaas ng Camera Translator o Text to FSL.',
        ),
        items: [
          GuideItem(icon: Icons.folder_rounded, title: Bi('Categories', 'Mga Kategorya'), body: Bi('Signs are grouped (Numbers, Greetings, Family, and more). Tap a folder to open it.', 'Naka-grupo ang mga sign (Numero, Pagbati, Pamilya, at iba pa). I-tap ang folder para buksan.')),
          GuideItem(icon: Icons.search, title: Bi('Search', 'Maghanap'), body: Bi('Type a word to find a sign quickly.', 'Mag-type ng salita para mabilis mahanap ang sign.')),
          GuideItem(icon: Icons.sort_rounded, title: Bi('Sort', 'Ayusin'), body: Bi('Order signs by A–Z, Z–A, or Newest.', 'Ayusin ang mga sign ayon sa A–Z, Z–A, o Pinakabago.')),
          GuideItem(
            icon: Icons.menu_book_rounded,
            title: Bi('How to sign', 'Paano i-sign'),
            body: Bi('Shows the hand shape, palm direction, where to sign, the movement, and tips (in Text to FSL). Some signs have only the video.', 'Ipinapakita ang hugis ng kamay, harap ng palad, saan isi-sign, ang galaw, at mga tip (sa Text to FSL). May mga sign na video lang ang mayroon.'),
          ),
          GuideItem(icon: Icons.play_circle_fill_rounded, title: Bi('Play', 'I-play'), body: Bi('Watch the sign video (in Text to FSL).', 'Panoorin ang sign video (sa Text to FSL).')),
        ],
      ),
    ],
  ),

  // ───────────────────────────── Settings
  GuideSection(
    id: 'settings',
    icon: Icons.settings_rounded,
    title: Bi('Settings', 'Settings'),
    subtitle: Bi('Theme, language, voice, guide', 'Tema, wika, boses, gabay'),
    pages: [
      GuidePage(
        title: Bi('Settings', 'Settings'),
        items: [
          GuideItem(icon: Icons.dark_mode_rounded, title: Bi('Dark Mode', 'Dark Mode'), body: Bi('Switch between light and dark colors.', 'Magpalit sa maliwanag at madilim na kulay.')),
          GuideItem(icon: Icons.translate_rounded, title: Bi('Language', 'Wika'), body: Bi('Choose English or Tagalog for the app\'s text, sign names and voice.', 'Pumili ng English o Tagalog para sa text, pangalan ng sign at boses ng app.')),
          GuideItem(icon: Icons.record_voice_over_rounded, title: Bi('Voice', 'Boses'), body: Bi('Choose a male or female voice for speaking.', 'Pumili ng boses ng lalaki o babae sa pagsasalita.')),
          GuideItem(icon: Icons.help_outline_rounded, title: Bi('App Guide', 'Gabay sa App'), body: Bi('Open this guide again: all of it, or just one screen.', 'Buksan muli ang gabay na ito: lahat, o isang screen lang.')),
          GuideItem(icon: Icons.info_outline_rounded, title: Bi('About, Developers, Terms, Contact Us', 'Tungkol, Developer, Tuntunin, Makipag-ugnayan'), body: Bi('Info about the app and the team, and how to reach us.', 'Impormasyon tungkol sa app at sa team, at paano kami makontak.')),
        ],
      ),
    ],
  ),
];
