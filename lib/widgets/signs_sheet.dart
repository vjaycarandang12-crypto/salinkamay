import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Map<String, String> displayNames = {
  'TAPOSNA': 'TAPOS NA',
  'INGATKA': 'INGAT KA',
};

String displayLabel(String l) => displayNames[l] ?? l;

enum _SortMode { az, za, newest }
enum _LabelCategory { letter, number, word }

_LabelCategory _getCategory(String raw) {
  final display = displayLabel(raw).trim();
  final numVal = int.tryParse(display) ?? int.tryParse(raw.trim());
  if (numVal != null) {
    return _LabelCategory.number;
  }
  if (display.length == 1) {
    return _LabelCategory.letter;
  }
  return _LabelCategory.word;
}

class _SignGroupSection {
  final String title;
  final List<String> items;
  _SignGroupSection(this.title, this.items);
}

class SignsSheet extends StatefulWidget {
  final List<String> labels;
  final SharedPreferences prefs;
  final List<String>? manifestOrderLabels;

  const SignsSheet({
    super.key,
    required this.labels,
    required this.prefs,
    this.manifestOrderLabels,
  });

  @override
  State<SignsSheet> createState() => _SignsSheetState();
}

class _SignsSheetState extends State<SignsSheet> {
  final TextEditingController _search = TextEditingController();
  _SortMode _sort = _SortMode.az;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _search.addListener(() {
      setState(() => _query = _search.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<String> get _filtered {
    return _query.isEmpty
        ? List<String>.from(widget.labels)
        : widget.labels
              .where(
                (l) =>
                    displayLabel(l).toLowerCase().contains(_query) ||
                    l.toLowerCase().contains(_query),
              )
              .toList();
  }

  List<_SignGroupSection> _getGroupedSections(List<String> labels) {
    final letters = <String>[];
    final numbers = <String>[];
    final words = <String>[];

    for (final l in labels) {
      switch (_getCategory(l)) {
        case _LabelCategory.letter:
          letters.add(l);
          break;
        case _LabelCategory.number:
          numbers.add(l);
          break;
        case _LabelCategory.word:
          words.add(l);
          break;
      }
    }

    void sortList(List<String> list, {bool isNumber = false}) {
      if (_sort == _SortMode.az) {
        if (isNumber) {
          list.sort((a, b) {
            final na = int.tryParse(displayLabel(a)) ?? int.tryParse(a) ?? 0;
            final nb = int.tryParse(displayLabel(b)) ?? int.tryParse(b) ?? 0;
            return na.compareTo(nb);
          });
        } else {
          list.sort((a, b) => displayLabel(a).toUpperCase().compareTo(displayLabel(b).toUpperCase()));
        }
      } else if (_sort == _SortMode.za) {
        if (isNumber) {
          list.sort((a, b) {
            final na = int.tryParse(displayLabel(a)) ?? int.tryParse(a) ?? 0;
            final nb = int.tryParse(displayLabel(b)) ?? int.tryParse(b) ?? 0;
            return nb.compareTo(na);
          });
        } else {
          list.sort((a, b) => displayLabel(b).toUpperCase().compareTo(displayLabel(a).toUpperCase()));
        }
      } else { // _SortMode.newest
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

    sortList(letters);
    sortList(numbers, isNumber: true);
    sortList(words);

    final result = <_SignGroupSection>[];
    if (letters.isNotEmpty) result.add(_SignGroupSection('Letters', letters));
    if (numbers.isNotEmpty) result.add(_SignGroupSection('Numbers', numbers));
    if (words.isNotEmpty) result.add(_SignGroupSection('Words', words));
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final filteredLabels = _filtered;
    final sections = _getGroupedSections(filteredLabels);

    final List<dynamic> listElements = [];
    for (final sec in sections) {
      listElements.add(sec.title);
      for (final raw in sec.items) {
        listElements.add({'raw': raw, 'display': displayLabel(raw)});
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
                        'Total signs: ${filteredLabels.length}',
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
                    hintText: 'Search signs…',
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
                      label: 'Newest',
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
                    ? const Center(
                        child: Text(
                          'No signs found',
                          style: TextStyle(color: Colors.white38),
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
                              child: Center(
                                child: Text(
                                  display.length == 1
                                      ? display
                                      : display.substring(0, 1),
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
                            subtitle: raw != display
                                ? Text(
                                    raw,
                                    style: const TextStyle(
                                      color: Colors.white38,
                                      fontSize: 11,
                                    ),
                                  )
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
