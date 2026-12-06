import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:salinkamay/utils/language_provider.dart';
import 'package:salinkamay/widgets/sign_guide_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Map<String, String> displayNames = {
  'TAPOSNA': 'TAPOS NA',
  'INGATKA': 'INGAT KA',
  'ALAMKO': 'ALAM KO',
  'ANONGGINAGAWAMO': 'ANONG GINAGAWA MO',
  'ANONGPANGALANMO': 'ANONG PANGALAN MO',
  'DALAWANGBUWAN': 'DALAWANG BUWAN',
  'DALAWANGLINGGO': 'DALAWANG LINGGO',
  'DALAWANGTAON': 'DALAWANG TAON',
  'GUSTOMOKUMAIN': 'GUSTO MO KUMAIN',
  'GUTOMAKO': 'GUTOM AKO',
  'HINDIKOALAM': 'HINDI KO ALAM',
  'HINDIKONAIINTINDIHAN': 'HINDI KO NAIINTINDIHAN',
  'ISANGBUWAN': 'ISANG BUWAN',
  'ISANGLINGGO': 'ISANG LINGGO',
  'ISANGTAON': 'ISANG TAON',
  'KAMUSTAKA': 'KAMUSTA KA',
  'MABUTIAKO': 'MABUTI AKO',
  'MABUTINAMAN': 'MABUTI NAMAN',
  'MAGANDANGARAW': 'MAGANDANG ARAW',
  'MAGANDANGGABI': 'MAGANDANG GABI',
  'MAGANDANGHAPON': 'MAGANDANG HAPON',
  'MAGANDANGTANGHALI': 'MAGANDANG TANGHALI',
  'MAHUSAYAKO': 'MAHUSAY AKO',
  'MASAYAAKONGMAKILALAKA': 'MASAYA AKONG MAKILALA KA',
  'NAIINTINDIHANKO': 'NAIINTINDIHAN KO',
  'PASENSYAKANA': 'PASENSYA KA NA',
  'TATLONGBUWAN': 'TATLONG BUWAN',
  'TATLONGTAON': 'TATLONG TAON',
  'UMINOMNANGTUBIG': 'UMINOM NANG TUBIG',
  'UUWINAAKO': 'UUWI NA AKO',
  'BABAE GIRL': 'BABAE (BATA)',
  'BABAE WOMAN': 'BABAE (MATANDA)',
  'LALAKI BOY': 'LALAKI (BATA)',
  'LALAKI MAN': 'LALAKI (MATANDA)',
  'PINSAN FEMALE': 'PINSAN (BABAE)',
  'PINSAN MALE': 'PINSAN (LALAKI)',
  'PAMANGKIN NIECE': 'PAMANGKIN (BABAE)',
  'PAMANGKIN NEPHEW': 'PAMANGKIN (LALAKI)',
  'NABIYUDA WIFE': 'NABIYUDA (BABAE)',
  'NABIYUDA HUSBAND': 'NABIYUDA (LALAKI)',
  'MGAANAK': 'MGA ANAK',
  'SYA': 'SIYA',
  'PLEASE': 'PAKIUSAP',
  'EARTHQUAKE': 'LINDOL',
  'FLOOD': 'BAHA',
  'LANDSLIDE': 'PAGGUHO NG LUPA',
  'TYPHOON': 'BAGYO',
  'VOLCANICERUPTION': 'PAGPUTOK NG BULKAN',
};

String displayLabel(String l) => displayNames[l] ?? l;

// English meaning of each word sign, used when the app language is English.
const Map<String, String> englishNames = {
  'ABO': 'GRAY', 'AGAHAN': 'BREAKFAST', 'ALAMKO': 'I KNOW', 'ALIN': 'WHICH',
  'ANAK': 'CHILD', 'ANO': 'WHAT', 'ANONGGINAGAWAMO': 'WHAT ARE YOU DOING',
  'ANONGPANGALANMO': 'WHAT IS YOUR NAME', 'ARAW': 'DAY', 'ASUL': 'BLUE',
  'ATE': 'OLDER SISTER', 'BAGYO': 'TYPHOON', 'BAKA': 'MAYBE', 'BAKIT': 'WHY',
  'BASAHIN': 'READ', 'BERDE': 'GREEN', 'BUHAWI': 'TORNADO', 'BUWAN': 'MONTH',
  'DALAWANGBUWAN': 'TWO MONTHS', 'DALAWANGLINGGO': 'TWO WEEKS',
  'DALAWANGTAON': 'TWO YEARS', 'DILAW': 'YELLOW', 'GINTO': 'GOLD',
  'GURO': 'TEACHER', 'GUSTOMOKUMAIN': 'DO YOU WANT TO EAT',
  'GUTOMAKO': 'I AM HUNGRY', 'HAPUNAN': 'DINNER', 'HINDI': 'NO',
  'HINDIKOALAM': 'I DO NOT KNOW', 'HINDIKONAIINTINDIHAN': 'I DO NOT UNDERSTAND',
  'HIWALAY': 'SEPARATED', 'ILAN': 'HOW MANY', 'INGATKA': 'TAKE CARE',
  'INUMIN': 'DRINK', 'ISANGBUWAN': 'ONE MONTH', 'ISANGLINGGO': 'ONE WEEK',
  'ISANGTAON': 'ONE YEAR', 'ITIM': 'BLACK', 'KAHEL': 'ORANGE', 'KAILAN': 'WHEN',
  'KAMUSTA': 'HELLO', 'KAMUSTAKA': 'HOW ARE YOU', 'KANIN': 'RICE',
  'KANINONG': 'WHOSE', 'KASAL': 'MARRIED', 'KAYUMANGGI': 'BROWN',
  'KOMPYUTER': 'COMPUTER', 'KUMAIN': 'EAT', 'KUYA': 'OLDER BROTHER',
  'LEKTYUR': 'LECTURE', 'LIBRO': 'BOOK', 'LINGGO': 'WEEK', 'LOLA': 'GRANDMOTHER',
  'LOLO': 'GRANDFATHER', 'MABUTIAKO': 'I AM FINE', 'MABUTINAMAN': 'I AM GOOD',
  'MAGANDANG UMAGA': 'GOOD MORNING', 'MAGANDANGARAW': 'GOOD DAY',
  'MAGANDANGGABI': 'GOOD EVENING', 'MAGANDANGHAPON': 'GOOD AFTERNOON',
  'MAGANDANGTANGHALI': 'GOOD NOON', 'MAGKANO': 'HOW MUCH', 'MAGULANG': 'PARENTS',
  'MAHUSAYAKO': 'I AM DOING WELL', 'MAMA': 'MOM',
  'MASAYAAKONGMAKILALAKA': 'NICE TO MEET YOU', 'MGAANAK': 'CHILDREN',
  'MORENA': 'BROWN-SKINNED', 'NAIINTINDIHANKO': 'I UNDERSTAND', 'NUMERO': 'NUMBER',
  'OO': 'YES', 'OPO': 'YES', 'PAANO': 'HOW', 'PAARALAN': 'SCHOOL',
  'PAMILYA': 'FAMILY', 'PAPA': 'DAD', 'PASENSYAKANA': 'SORRY', 'PULA': 'RED',
  'PUTI': 'WHITE', 'ROSAS': 'PINK', 'SAAN': 'WHERE', 'SALAMAT': 'THANK YOU',
  'SINO': 'WHO', 'TANGHALIAN': 'LUNCH', 'TAO': 'PERSON', 'TAON': 'YEAR',
  'TAPOSNA': 'DONE', 'TATLONGBUWAN': 'THREE MONTHS', 'TATLONGTAON': 'THREE YEARS',
  'TURO': 'TEACH', 'UBE': 'PURPLE', 'ULAN': 'RAIN', 'ULAP': 'CLOUD',
  'UMINOMNANGTUBIG': 'DRINK WATER', 'UUWINAAKO': 'I AM GOING HOME',
  'AKO': 'I', 'IKAW': 'YOU', 'SYA': 'HE/SHE', 'TAYO': 'WE', 'KAMI': 'WE',
  'SILA': 'THEY', 'KAYO': 'YOU ALL', 'GOODMORNING': 'GOOD MORNING',
  'PLEASE': 'PLEASE',
  'EARTHQUAKE': 'EARTHQUAKE', 'FLOOD': 'FLOOD', 'LANDSLIDE': 'LANDSLIDE',
  'TYPHOON': 'TYPHOON', 'VOLCANICERUPTION': 'VOLCANIC ERUPTION',
  'SIYA': 'HE/SHE', 'MGA ANAK': 'CHILDREN', 'NANAY': 'MOTHER', 'TATAY': 'FATHER',
  'AMA-AMA': 'STEPFATHER', 'MADRASTA': 'STEPMOTHER', 'ANAK NA BABAE': 'DAUGHTER',
  'ANAK NA LALAKI': 'SON', 'APO NA BABAE': 'GRANDDAUGHTER',
  'APO NA LALAKI': 'GRANDSON', 'BAYAW': 'BROTHER-IN-LAW', 'HIPAG': 'SISTER-IN-LAW',
  'GINANG': 'MRS.', 'GINOO': 'MR.', 'HIWALAYAN': 'DIVORCE',
  'KAMAG-ANAK': 'RELATIVE', 'KAPATID NA LALAKI': 'BROTHER',
  'KAPATID SA LABAS': 'HALF-SIBLING', 'MAGPATIBAY': 'ADOPT',
  'MAY ASAWA': 'HAS A SPOUSE', 'WALANG ASAWA': 'SINGLE', 'NAKASAL': 'WEDDED',
  'NABIYUDA HUSBAND': 'WIDOWER', 'NABIYUDA WIFE': 'WIDOW',
  'PAMANGKIN NEPHEW': 'NEPHEW', 'PAMANGKIN NIECE': 'NIECE',
  'PANGANGANAK': 'CHILDBIRTH', 'PINSAN FEMALE': 'COUSIN (FEMALE)',
  'PINSAN MALE': 'COUSIN (MALE)', 'SANGGOL': 'BABY', 'TIYA': 'AUNT',
  'TIYUHIN': 'UNCLE', 'ULILA': 'ORPHAN', 'BABAE GIRL': 'GIRL',
  'BABAE WOMAN': 'WOMAN', 'LALAKI BOY': 'BOY', 'LALAKI MAN': 'MAN',
  'ZERO': 'ZERO',
};

enum _SortMode { az, za, newest }

enum _LabelCategory { letter, number, greeting, family, common, emergency, school }

// Word labels per folder; any other word goes to Common Words.
const Set<String> _greetingWords = {
  'KAMUSTA', 'KAMUSTAKA', 'MAGANDANG UMAGA', 'MAGANDANGARAW',
  'MAGANDANGGABI', 'MAGANDANGHAPON', 'MAGANDANGTANGHALI', 'SALAMAT',
  'INGATKA', 'MASAYAAKONGMAKILALAKA', 'MABUTIAKO', 'MABUTINAMAN',
  'PASENSYAKANA', 'PLEASE', 'ANONGPANGALANMO',
};
const Set<String> _familyWords = {
  'AMA-AMA', 'ANAK NA BABAE', 'ANAK NA LALAKI', 'ANAK', 'APO NA BABAE',
  'APO NA LALAKI', 'ATE', 'BAYAW', 'GINANG', 'GINOO', 'HIPAG', 'HIWALAY',
  'HIWALAYAN', 'KAMAG-ANAK', 'KAPATID NA LALAKI', 'KAPATID SA LABAS',
  'KASAL', 'KUYA', 'LOLA', 'LOLO', 'MADRASTA', 'MAGPATIBAY', 'MAY ASAWA',
  'MGA ANAK', 'MGAANAK', 'NABIYUDA HUSBAND', 'NABIYUDA WIFE', 'NAKASAL',
  'NANAY', 'PAMANGKIN NEPHEW', 'PAMANGKIN NIECE', 'PAMILYA', 'PANGANGANAK',
  'PINSAN FEMALE', 'PINSAN MALE', 'SANGGOL', 'TATAY', 'TIYA', 'TIYUHIN',
  'ULILA', 'WALANG ASAWA', 'MAGULANG', 'MAMA', 'PAPA', 'BABAE GIRL',
  'BABAE WOMAN', 'LALAKI BOY', 'LALAKI MAN',
};
// Emergency signs: shown with a red warning in Camera Translator
const Set<String> emergencyWords = {
  'BAGYO', 'BUHAWI', 'EARTHQUAKE', 'FLOOD', 'LANDSLIDE', 'TYPHOON', 'VOLCANICERUPTION',
};
const Set<String> _schoolWords = {
  'GURO', 'PAARALAN', 'LIBRO', 'BASAHIN', 'LEKTYUR', 'KOMPYUTER', 'TURO',
  'NUMERO',
};

// Tagalog number labels (video names) -> numeric value.
final Map<String, int> _tagalogNumbers = () {
  const ones = [
    'ZERO',
    'ISA',
    'DALAWA',
    'TATLO',
    'APAT',
    'LIMA',
    'ANIM',
    'PITO',
    'WALO',
    'SIYAM',
  ];
  const teens = [
    'SAMPU',
    'LABING-ISA',
    'LABINDALAWA',
    'LABINTATLO',
    'LABING-APAT',
    'LABINLIMA',
    'LABING-ANIM',
    'LABIMPITO',
    'LABINGWALO',
    'LABINSIYAM',
  ];
  const tens = [
    '',
    '',
    'DALAWAMPU',
    'TATLUMPU',
    'APATNAPU',
    'LIMAMPU',
    'ANIMNAPU',
    'PITUMPU',
    'WALUMPU',
    'SIYAMNAPU',
  ];
  final m = <String, int>{};
  for (int i = 0; i < 10; i++) {
    m[ones[i]] = i;
    m[teens[i]] = 10 + i;
  }
  for (int t = 2; t < 10; t++) {
    m[tens[t]] = t * 10;
    for (int o = 1; o < 10; o++) {
      m["${tens[t]}'T ${ones[o]}"] = t * 10 + o;
    }
  }
  m['SANDAAN'] = 100;
  m['SANLIBO'] = 1000;
  m['ISANG MILYON'] = 1000000;
  m['ISANG BILYON'] = 1000000000;
  m['ISANG TRILYON'] = 1000000000000;
  m['DAAN'] = 100;
  m['LIBO'] = 1000;
  m['MILYON'] = 1000000;
  m['BILYON'] = 1000000000;
  m['TRILYON'] = 1000000000000;
  return m;
}();

int? _numberValue(String raw) {
  final display = displayLabel(raw).trim();
  return int.tryParse(display) ??
      int.tryParse(raw.trim()) ??
      _tagalogNumbers[display.toUpperCase().replaceAll('’', "'")];
}

// English words for a number, e.g. 25 -> TWENTY-FIVE, 1000 -> ONE THOUSAND.
String _englishNumber(int n) {
  const ones = [
    'ZERO', 'ONE', 'TWO', 'THREE', 'FOUR', 'FIVE', 'SIX', 'SEVEN', 'EIGHT',
    'NINE', 'TEN', 'ELEVEN', 'TWELVE', 'THIRTEEN', 'FOURTEEN', 'FIFTEEN',
    'SIXTEEN', 'SEVENTEEN', 'EIGHTEEN', 'NINETEEN',
  ];
  const tens = [
    '', '', 'TWENTY', 'THIRTY', 'FORTY', 'FIFTY', 'SIXTY', 'SEVENTY',
    'EIGHTY', 'NINETY',
  ];
  if (n < 20) return ones[n];
  if (n < 100) return tens[n ~/ 10] + (n % 10 == 0 ? '' : '-${ones[n % 10]}');
  const units = [
    [1000000000000, 'TRILLION'],
    [1000000000, 'BILLION'],
    [1000000, 'MILLION'],
    [1000, 'THOUSAND'],
    [100, 'HUNDRED'],
  ];
  for (final u in units) {
    final size = u[0] as int;
    if (n >= size) {
      final rest = n % size;
      return '${_englishNumber(n ~/ size)} ${u[1]}${rest == 0 ? '' : ' ${_englishNumber(rest)}'}';
    }
  }
  return '$n';
}

// Badge text: numeral for numbers, "#" for million and up, else first letter.
String _badgeText(String raw, String display) {
  final n = _numberValue(raw);
  if (n != null) return n >= 1000000 ? '#' : '$n';
  return display.length == 1 ? display : display.substring(0, 1);
}

_LabelCategory _getCategory(String raw) {
  final display = displayLabel(raw).trim();
  final numVal = _numberValue(raw);
  if (numVal != null) {
    return _LabelCategory.number;
  }
  if (display.length == 1) {
    return _LabelCategory.letter;
  }
  final key = raw.trim().toUpperCase();
  if (_greetingWords.contains(key)) return _LabelCategory.greeting;
  if (_familyWords.contains(key)) return _LabelCategory.family;
  if (emergencyWords.contains(key)) return _LabelCategory.emergency;
  if (_schoolWords.contains(key)) return _LabelCategory.school;
  return _LabelCategory.common;
}

class _SignGroupSection {
  final String title;
  final List<String> items;
  _SignGroupSection(this.title, this.items);
}

String _groupTitle(BuildContext context, String title) {
  switch (title) {
    case 'Numbers':
      return context.tr('Numbers', 'Mga Numero');
    case 'Greetings':
      return context.tr('Greetings', 'Mga Pagbati');
    case 'Family Words':
      return context.tr('Family Words', 'Mga Salita sa Pamilya');
    case 'Common Words':
      return context.tr('Common Words', 'Mga Karaniwang Salita');
    case 'Emergency Words':
      return context.tr('Emergency Words', 'Mga Salita sa Emergency');
    case 'School-Related Words':
      return context.tr('School-Related Words', 'Mga Salita sa Paaralan');
    default:
      return title;
  }
}

// Row at the top of an opened category that goes back to the category list.
class _BackRow {
  final String title;
  _BackRow(this.title);
}

class SignsSheet extends StatefulWidget {
  final List<String> labels;
  final SharedPreferences prefs;
  final List<String>? manifestOrderLabels;
  // Plays a sign in Text to FSL; null hides the play buttons.
  final ValueChanged<String>? onPlay;

  const SignsSheet({
    super.key,
    required this.labels,
    required this.prefs,
    this.manifestOrderLabels,
    this.onPlay,
  });

  @override
  State<SignsSheet> createState() => _SignsSheetState();
}

class _SignsSheetState extends State<SignsSheet> {
  final TextEditingController _search = TextEditingController();
  _SortMode _sort = _SortMode.az;
  String _query = '';
  // Category opened from the category list; null = show the categories only.
  String? _openCategory;
  // Upper-case names of signs that still have a video in assets/videos/.
  // Guide and play buttons are hidden for signs whose video was deleted.
  Set<String> _withVideo = {};

  @override
  void initState() {
    super.initState();
    AssetManifest.loadFromAssetBundle(rootBundle)
        .then((m) {
          final names = <String>{};
          for (final p in m.listAssets()) {
            if (!p.startsWith('assets/videos/')) continue;
            final f = p.split('/').last;
            final dot = f.lastIndexOf('.');
            names.add((dot == -1 ? f : f.substring(0, dot)).toUpperCase());
          }
          if (mounted) setState(() => _withVideo = names);
        })
        .catchError((_) {});
    _search.addListener(() {
      setState(() => _query = _search.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _play(String raw) {
    Navigator.pop(context);
    widget.onPlay!(raw);
  }

  void _showGuide(String raw, String display) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SignGuideSheet(
        label: raw,
        display: display,
        onPlay: widget.onPlay == null ? null : () => _play(raw),
      ),
    );
  }

  // Name shown in the list: English meaning when the app is in English.
  String _shown(String raw) {
    final n = _numberValue(raw);
    final en = n != null && n >= 0 && int.tryParse(raw.trim()) == null
        ? _englishNumber(n)
        : (englishNames[raw] ?? displayLabel(raw));
    return context.tr(en, displayLabel(raw));
  }

  List<String> get _filtered {
    return _query.isEmpty
        ? List<String>.from(widget.labels)
        : widget.labels
              .where(
                (l) =>
                    displayLabel(l).toLowerCase().contains(_query) ||
                    (englishNames[l]?.toLowerCase().contains(_query) ??
                        false) ||
                    _shown(l).toLowerCase().contains(_query) ||
                    l.toLowerCase().contains(_query),
              )
              .toList();
  }

  List<_SignGroupSection> _getGroupedSections(List<String> labels) {
    final groups = {for (final c in _LabelCategory.values) c: <String>[]};
    for (final l in labels) {
      groups[_getCategory(l)]!.add(l);
    }

    void sortList(List<String> list, {bool isNumber = false}) {
      if (_sort == _SortMode.az) {
        if (isNumber) {
          list.sort((a, b) {
            final na = _numberValue(a) ?? 0;
            final nb = _numberValue(b) ?? 0;
            return na.compareTo(nb);
          });
        } else {
          list.sort(
            (a, b) => _shown(a).toUpperCase().compareTo(_shown(b).toUpperCase()),
          );
        }
      } else if (_sort == _SortMode.za) {
        if (isNumber) {
          list.sort((a, b) {
            final na = _numberValue(a) ?? 0;
            final nb = _numberValue(b) ?? 0;
            return nb.compareTo(na);
          });
        } else {
          list.sort(
            (a, b) => _shown(b).toUpperCase().compareTo(_shown(a).toUpperCase()),
          );
        }
      } else {
        // _SortMode.newest
        if (widget.manifestOrderLabels != null) {
          final manifestList = widget.manifestOrderLabels!;
          list.sort((a, b) {
            final idxA = manifestList.indexOf(a);
            final idxB = manifestList.indexOf(b);
            return idxB.compareTo(idxA);
          });
        } else {
          list.sort((a, b) {
            final ta = widget.prefs.getInt('label_first_seen_$a') ?? 0;
            final tb = widget.prefs.getInt('label_first_seen_$b') ?? 0;
            return tb.compareTo(ta);
          });
        }
      }
    }

    const titles = {
      _LabelCategory.letter: 'Fingerspelling',
      _LabelCategory.number: 'Numbers',
      _LabelCategory.greeting: 'Greetings',
      _LabelCategory.family: 'Family Words',
      _LabelCategory.common: 'Common Words',
      _LabelCategory.emergency: 'Emergency Words',
      _LabelCategory.school: 'School-Related Words',
    };
    final result = <_SignGroupSection>[];
    for (final c in _LabelCategory.values) {
      final list = groups[c]!;
      if (list.isEmpty) continue;
      sortList(list, isNumber: c == _LabelCategory.number);
      result.add(_SignGroupSection(titles[c]!, list));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final filteredLabels = _filtered;
    final sections = _getGroupedSections(filteredLabels);

    // No search: show only the categories, or the signs of the opened one.
    // Searching lists the matching signs of every category.
    final List<dynamic> listElements = [];
    if (_query.isEmpty && _openCategory == null) {
      listElements.addAll(sections);
    } else {
      final shown = _query.isEmpty
          ? sections.where((s) => s.title == _openCategory)
          : sections;
      if (_query.isEmpty) listElements.add(_BackRow(_openCategory!));
      for (final sec in shown) {
        if (_query.isNotEmpty) listElements.add(sec.title);
        for (final raw in sec.items) {
          listElements.add({'raw': raw, 'display': _shown(raw)});
        }
      }
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      snap: true,
      snapSizes: const [0.5, 0.75, 0.95],
      builder: (_, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0F172A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              // ── drag handle ──
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),

              // ── header ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${context.tr('Total signs', 'Kabuuang sign')}: ${filteredLabels.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white54),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // ── search field ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _search,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: context.tr('Search signs…', 'Maghanap ng sign…'),
                    hintStyle: const TextStyle(color: Colors.white38),
                    prefixIcon: const Icon(Icons.search, color: Colors.white38),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.clear,
                              color: Colors.white38,
                            ),
                            onPressed: () => _search.clear(),
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // ── sort chips ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _SortChip(
                      label: 'A–Z',
                      selected: _sort == _SortMode.az,
                      onTap: () => setState(() => _sort = _SortMode.az),
                    ),
                    const SizedBox(width: 8),
                    _SortChip(
                      label: 'Z–A',
                      selected: _sort == _SortMode.za,
                      onTap: () => setState(() => _sort = _SortMode.za),
                    ),
                    const SizedBox(width: 8),
                    _SortChip(
                      label: context.tr('Newest', 'Pinakabago'),
                      selected: _sort == _SortMode.newest,
                      onTap: () => setState(() => _sort = _SortMode.newest),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              const Divider(color: Colors.white12, height: 1),

              // ── list ──
              Expanded(
                child: listElements.isEmpty
                    ? Center(
                        child: Text(
                          context.tr(
                            'No signs found',
                            'Walang nahanap na sign',
                          ),
                          style: const TextStyle(color: Colors.white38),
                        ),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 12,
                        ),
                        itemCount: listElements.length,
                        itemBuilder: (_, i) {
                          final element = listElements[i];
                          if (element is _SignGroupSection) {
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E3A8A),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.folder_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              title: Text(
                                _groupTitle(context, element.title),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                              subtitle: Text(
                                '${element.items.length} ${context.tr('signs', 'sign')}',
                                style: const TextStyle(
                                  color: Colors.white38,
                                  fontSize: 12,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.chevron_right,
                                color: Colors.white54,
                              ),
                              onTap: () =>
                                  setState(() => _openCategory = element.title),
                            );
                          }
                          if (element is _BackRow) {
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 0,
                              ),
                              leading: const Icon(
                                Icons.arrow_back,
                                color: Color(0xFF3B82F6),
                              ),
                              title: Text(
                                _groupTitle(context, element.title),
                                style: const TextStyle(
                                  color: Color(0xFF3B82F6),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              onTap: () => setState(() => _openCategory = null),
                            );
                          }
                          if (element is String) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                              child: Text(
                                element,
                                style: const TextStyle(
                                  color: Color(0xFF3B82F6),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            );
                          }

                          final itemMap = element as Map;
                          final raw = itemMap['raw'] as String;
                          final display = itemMap['display'] as String;
                          // Guide/play only in Text to FSL (onPlay set).
                          final hasVideo = widget.onPlay != null &&
                              _withVideo.contains(
                            raw.toUpperCase(),
                          );
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 2,
                            ),
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E3A8A),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.all(4),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _badgeText(raw, display),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            title: Text(
                              display,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                                fontSize: 15,
                              ),
                            ),
                            trailing: !hasVideo
                                ? null
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: context.tr(
                                          'How to sign',
                                          'Paano i-sign',
                                        ),
                                        icon: const Icon(
                                          Icons.menu_book_rounded,
                                          color: Color(0xFF60A5FA),
                                        ),
                                        onPressed: () =>
                                            _showGuide(raw, display),
                                      ),
                                      if (widget.onPlay != null)
                                        IconButton(
                                          tooltip: context.tr('Play', 'I-play'),
                                          icon: const Icon(
                                            Icons.play_circle_fill_rounded,
                                            color: Color(0xFF2B6BFF),
                                            size: 30,
                                          ),
                                          onPressed: () => _play(raw),
                                        ),
                                    ],
                                  ),
                            onTap: hasVideo
                                ? () => _showGuide(raw, display)
                                : null,
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SortChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SortChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF2B6BFF) : const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? const Color(0xFF2B6BFF) : Colors.white12,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white54,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
