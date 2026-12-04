import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/utils/guide_content.dart';
import 'package:salinkamay/utils/language_provider.dart';

/// Set to true once the first-run guide is finished or skipped.
const String guideSeenKey = 'guideSeen';

/// Step-by-step app guide. Shows [sectionIds] (all sections when null).
/// With [firstRun], starts with a language picker and goes to Home when done.
class GuideScreen extends StatefulWidget {
  final List<String>? sectionIds;
  final bool firstRun;
  const GuideScreen({super.key, this.sectionIds, this.firstRun = false});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  final PageController _controller = PageController();
  int _index = 0;

  late final List<(GuideSection, GuidePage)> _pages = [
    for (final s in guideSections)
      if (widget.sectionIds == null || widget.sectionIds!.contains(s.id))
        for (final p in s.pages) (s, p),
  ];

  int get _count => _pages.length + (widget.firstRun ? 1 : 0);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (widget.firstRun) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(guideSeenKey, true);
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    } else {
      Navigator.pop(context);
    }
  }

  void _go(int delta) {
    final next = _index + delta;
    if (next >= _count) {
      _finish();
      return;
    }
    if (next < 0) return;
    _controller.animateToPage(next, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final tl = lang.isTagalog;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLast = _index == _count - 1;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          decoration: BoxDecoration(
            gradient: isDark ? AppTheme.darkGradient : AppTheme.blueGradient,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(25),
              bottomRight: Radius.circular(25),
            ),
          ),
          child: AppBar(
            automaticallyImplyLeading: false,
            title: Text(context.tr('App Guide', 'Gabay sa App'), style: const TextStyle(fontWeight: FontWeight.bold)),
            actions: [
              _LangToggle(isTagalog: tl, onChanged: lang.setTagalog),
              TextButton(
                onPressed: _finish,
                child: Text(
                  widget.firstRun ? context.tr('Skip', 'Laktawan') : context.tr('Close', 'Isara'),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: _count,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) {
                if (widget.firstRun && i == 0) {
                  return _LanguagePage(isTagalog: tl, onChanged: lang.setTagalog);
                }
                final (section, page) = _pages[i - (widget.firstRun ? 1 : 0)];
                return _GuidePageView(section: section, page: page, isTagalog: tl);
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 120,
                    child: _index > 0
                        ? TextButton(
                            onPressed: () => _go(-1),
                            child: FittedBox(fit: BoxFit.scaleDown, child: Text(context.tr('Back', 'Bumalik'))),
                          )
                        : null,
                  ),
                  Expanded(
                    child: Text(
                      '${_index + 1} / $_count',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w600),
                    ),
                  ),
                  SizedBox(
                    width: 120,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      onPressed: () => _go(1),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(isLast ? context.tr('Done', 'Tapos') : context.tr('Next', 'Susunod')),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LangToggle extends StatelessWidget {
  final bool isTagalog;
  final ValueChanged<bool> onChanged;
  const _LangToggle({required this.isTagalog, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () => onChanged(!isTagalog),
      child: Text(
        isTagalog ? 'TL' : 'EN',
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _LanguagePage extends StatelessWidget {
  final bool isTagalog;
  final ValueChanged<bool> onChanged;
  const _LanguagePage({required this.isTagalog, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 16),
          Image.asset('assets/images/logo2.png', width: 110, height: 110),
          const SizedBox(height: 20),
          const Text(
            'Choose your language',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Piliin ang iyong wika',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
          const SizedBox(height: 28),
          _option(context, 'English', 'Use the app in English', !isTagalog, () => onChanged(false)),
          const SizedBox(height: 12),
          _option(context, 'Tagalog', 'Gamitin ang app sa Tagalog', isTagalog, () => onChanged(true)),
          const SizedBox(height: 20),
          Text(
            isTagalog
                ? 'Mapapalitan mo ito anumang oras sa Settings.'
                : 'You can change this anytime in Settings.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _option(BuildContext context, String title, String subtitle, bool selected, VoidCallback onTap) {
    return Card(
      elevation: selected ? 4 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? AppTheme.accentBlue : Colors.transparent, width: 2),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: const Icon(Icons.translate_rounded, color: AppTheme.accentBlue),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        subtitle: Text(subtitle),
        trailing: Icon(
          selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
          color: selected ? AppTheme.accentBlue : Colors.grey,
        ),
        onTap: onTap,
      ),
    );
  }
}

class _GuidePageView extends StatelessWidget {
  final GuideSection section;
  final GuidePage page;
  final bool isTagalog;
  const _GuidePageView({required this.section, required this.page, required this.isTagalog});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.accentBlue : AppTheme.primaryBlue;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      children: [
        Row(
          children: [
            Icon(section.icon, size: 18, color: AppTheme.accentBlue),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                section.title.of(isTagalog).toUpperCase(),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.accentBlue, letterSpacing: 1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(page.title.of(isTagalog), style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: accent)),
        if (page.intro != null) ...[
          const SizedBox(height: 8),
          Text(page.intro!.of(isTagalog), style: const TextStyle(fontSize: 15, height: 1.4)),
        ],
        const SizedBox(height: 16),
        for (final item in page.items)
          Card(
            elevation: 1,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppTheme.accentBlue, shape: BoxShape.circle),
                    child: item.icon != null
                        ? Icon(item.icon, color: Colors.white, size: 22)
                        : FittedBox(
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Text(
                                item.badge ?? '',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title.of(isTagalog), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(height: 4),
                        Text(item.body.of(isTagalog), style: const TextStyle(fontSize: 13.5, height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Settings page: open the whole guide or the guide for one screen.
class GuideMenuPage extends StatelessWidget {
  const GuideMenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tl = Provider.of<LanguageProvider>(context).isTagalog;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = isDark ? AppTheme.accentBlue : AppTheme.primaryBlue;

    void open(List<String>? ids) => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => GuideScreen(sectionIds: ids)),
        );

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('App Guide', 'Gabay sa App'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: ListTile(
              leading: Icon(Icons.auto_stories_rounded, color: iconColor),
              title: Text(context.tr('All Guides', 'Lahat ng Gabay'), style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(context.tr('Go through every screen step by step', 'Isa-isahin ang bawat screen')),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              onTap: () => open(null),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
            child: Text(
              context.tr('Guide for a specific screen', 'Gabay para sa isang screen'),
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: Column(
              children: [
                for (int i = 0; i < guideSections.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    leading: Icon(guideSections[i].icon, color: iconColor),
                    title: Text(guideSections[i].title.of(tl), style: const TextStyle(fontWeight: FontWeight.w500)),
                    subtitle: Text(guideSections[i].subtitle.of(tl), style: const TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                    onTap: () => open([guideSections[i].id]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
