import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:salinkamay/utils/language_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

/// "HELLO 2 A" -> "HELLO": the name shared by a sign's A/B variant videos.
String signVariantBase(String l) {
  final m = RegExp(r'^(.*?)(?: 2)?(?: [AB])?$').firstMatch(l)!;
  return m[1]!.isEmpty ? l : m[1]!;
}

/// True if the video named [video] is [label] itself or a variant of it
/// ("HELLO 2 A" and "HELLO 2 B" both match "HELLO"; spaces and ' are ignored).
bool signVideoMatches(String video, String label) {
  final v = video.toUpperCase(), l = label.toUpperCase();
  if (v == l) return true;
  String norm(String s) => s.replaceAll(RegExp(r'[^A-Z0-9]'), '');
  final vb = signVariantBase(v);
  return vb != v && norm(vb) == norm(signVariantBase(l));
}

/// How-to guide for one sign: info text, pictures, the sign's video and
/// video links. Works for any sign; extra content comes from
/// assets/guides/guides.json and pictures in assets/guides/.
class SignGuideSheet extends StatefulWidget {
  final String label;
  final String display;
  final VoidCallback? onPlay;
  // Plays one named video; used for the per-version buttons when a sign has two variants.
  final ValueChanged<String>? onPlayLabel;

  const SignGuideSheet({
    super.key,
    required this.label,
    required this.display,
    this.onPlay,
    this.onPlayLabel,
  });

  @override
  State<SignGuideSheet> createState() => _SignGuideSheetState();
}

class _SignGuideSheetState extends State<SignGuideSheet> {
  String? _info;
  // Step-by-step fields from guides.json (hands, handshape, palm, ...).
  Map<String, String> _steps = {};
  List<Map<String, String>> _links = [];
  List<String> _images = [];
  // One video, or both variants (HELLO 2 A / HELLO 2 B) of the same sign.
  final List<VideoPlayerController> _videos = [];
  final List<String> _videoLabels = []; // video name of each entry in _videos
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final v in _videos) {
      v.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final label = widget.label;
    try {
      final json =
          jsonDecode(await rootBundle.loadString('assets/guides/guides.json'))
              as Map<String, dynamic>;
      final entry = json[label] ?? json[label.toUpperCase()];
      if (entry is Map) {
        _info = entry['info'] as String?;
        _steps = {
          for (final k in [..._stepKeys, ..._stepKeys.map((k) => '${k}_tl')])
            if (entry[k] is String) k: entry[k] as String,
        };
        final links = entry['links'];
        if (links is List) {
          _links = [
            for (final l in links)
              if (l is Map && l['url'] != null)
                {'title': '${l['title'] ?? l['url']}', 'url': '${l['url']}'},
          ];
        }
      }
    } catch (_) {}

    final videoPaths = <String>[];
    try {
      final assets = (await AssetManifest.loadFromAssetBundle(
        rootBundle,
      )).listAssets();
      final up = label.toUpperCase();
      _images = assets.where((p) {
        if (!p.startsWith('assets/guides/')) return false;
        final name = p.split('/').last;
        final dot = name.lastIndexOf('.');
        if (dot == -1) return false;
        final ext = name.substring(dot + 1).toLowerCase();
        if (!['png', 'jpg', 'jpeg', 'webp', 'gif'].contains(ext)) return false;
        final base = name.substring(0, dot).toUpperCase();
        return base == up ||
            RegExp('^${RegExp.escape(up)}_\\d+\$').hasMatch(base);
      }).toList()..sort();
      for (final p in assets) {
        if (!p.startsWith('assets/videos/')) continue;
        final name = p.split('/').last;
        final dot = name.lastIndexOf('.');
        if (dot == -1) continue;
        final n = name.substring(0, dot).toUpperCase();
        if (signVideoMatches(n, up)) {
          videoPaths.add(p);
        }
      }
      // By name without ".mp4", so FAST comes before FAST B.
      String stem(String p) => p.substring(0, p.lastIndexOf('.'));
      videoPaths.sort((a, b) => stem(a).compareTo(stem(b)));
    } catch (_) {}

    for (final videoPath in videoPaths) {
      try {
        // video_player can't open asset names with spaces; use a temp copy.
        final c = videoPath.contains(RegExp('[ Ñ]'))
            ? VideoPlayerController.file(await _assetToTempFile(videoPath))
            : VideoPlayerController.asset(videoPath);
        await c.initialize();
        await c.setVolume(0);
        await c.setLooping(true);
        if (!mounted) {
          c.dispose();
          return;
        }
        _videos.add(c);
        final file = videoPath.split('/').last;
        _videoLabels.add(file.substring(0, file.lastIndexOf('.')));
        c.play();
      } catch (_) {}
    }
    if (mounted) setState(() => _loaded = true);
  }

  Future<File> _assetToTempFile(String assetPath) async {
    final name = assetPath.split('/').last.replaceAll(RegExp(r"[ ']"), '_');
    final file = File('${Directory.systemTemp.path}/fsl_$name');
    if (!await file.exists()) {
      final data = await rootBundle.load(assetPath);
      await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
    }
    return file;
  }

  Future<void> _open(String url) async {
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr('Could not open link', 'Hindi mabuksan ang link'),
          ),
        ),
      );
    }
  }

  static const _stepKeys = [
    'hands',
    'handshape',
    'palm',
    'location',
    'motion',
    'tips',
  ];

  (IconData, String) _stepTitle(BuildContext context, String key) {
    switch (key) {
      case 'hands':
        return (Icons.pan_tool_alt_rounded, context.tr('Hands', 'Kamay'));
      case 'handshape':
        return (
          Icons.back_hand_rounded,
          context.tr('Hand shape & fingers', 'Hugis ng kamay at daliri'),
        );
      case 'palm':
        return (
          Icons.front_hand_rounded,
          context.tr('Palm facing', 'Harap ng palad'),
        );
      case 'location':
        return (
          Icons.place_rounded,
          context.tr('Where to sign', 'Saan isi-sign'),
        );
      case 'motion':
        return (Icons.gesture_rounded, context.tr('Movement', 'Galaw'));
      default:
        return (Icons.lightbulb_rounded, context.tr('Tips', 'Mga tip'));
    }
  }

  // Tagalog text (<key>_tl) when Tagalog is on, else English.
  String? _stepText(BuildContext context, String key) {
    final tagalog = Provider.of<LanguageProvider>(context).isTagalog;
    return tagalog ? (_steps['${key}_tl'] ?? _steps[key]) : _steps[key];
  }

  Widget _stepCard(BuildContext context, String key, String text) {
    final (icon, title) = _stepTitle(context, key);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF60A5FA), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF0F172A),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.display,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white54),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Text(
              context.tr('How to sign', 'Paano i-sign'),
              style: const TextStyle(color: Color(0xFF3B82F6), fontSize: 13),
            ),
            const SizedBox(height: 14),

            if (!_loaded)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),

            // ── sign video ──
            for (int i = 0; i < _videos.length; i++) ...[
              if (_videos.length > 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    context.tr(
                      'Version ${String.fromCharCode(65 + i)}',
                      'Bersyon ${String.fromCharCode(65 + i)}',
                    ),
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: _videos[i].value.aspectRatio,
                  child: VideoPlayer(_videos[i]),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // ── pictures ──
            for (final img in _images) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(img, fit: BoxFit.contain),
              ),
            ],

            const SizedBox(height: 16),

            // ── how to: hand, fingers, palm, location, movement, tips ──
            for (final k in _stepKeys)
              if (_stepText(context, k) case final text?)
                _stepCard(context, k, text),
            if (_steps.isNotEmpty)
              Text(
                context.tr(
                  'Left-handed? Mirror the video and use your left hand.',
                  'Kaliwete? Gayahin ang video gamit ang kaliwang kamay.',
                ),
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),

            // ── info ──
            if (_info != null || _steps.isEmpty)
              Text(
                _info ??
                    context.tr(
                      'Watch the video above and copy the hand shape, position and movement.',
                      'Panoorin ang video sa itaas at gayahin ang hugis, posisyon at galaw ng kamay.',
                    ),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),

            const SizedBox(height: 16),

            // ── video links ──
            for (final l in _links)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.play_circle_outline,
                  color: Color(0xFFEF4444),
                ),
                title: Text(
                  l['title']!,
                  style: const TextStyle(
                    color: Color(0xFF60A5FA),
                    decoration: TextDecoration.underline,
                    decorationColor: Color(0xFF60A5FA),
                  ),
                ),
                onTap: () => _open(l['url']!),
              ),

            if (widget.onPlayLabel != null && _videoLabels.length > 1) ...[
              for (int i = 0; i < _videoLabels.length; i++) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2B6BFF),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    context.tr(
                      'Play version ${String.fromCharCode(65 + i)}',
                      'I-play ang bersyon ${String.fromCharCode(65 + i)}',
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onPlayLabel!(_videoLabels[i]);
                  },
                ),
              ],
            ] else if (widget.onPlay != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2B6BFF),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(
                  context.tr('Play in Text to FSL', 'I-play sa Text to FSL'),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  widget.onPlay!();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Plays one sign's avatar video in a popup (Camera Translator sign list).
class SignVideoDialog extends StatefulWidget {
  final String video; // video name in assets/videos/, e.g. "THANK YOU 2 A"
  final String display;

  const SignVideoDialog({super.key, required this.video, required this.display});

  @override
  State<SignVideoDialog> createState() => _SignVideoDialogState();
}

class _SignVideoDialogState extends State<SignVideoDialog> {
  VideoPlayerController? _c;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final path = 'assets/videos/${widget.video}.mp4';
    try {
      VideoPlayerController c;
      if (path.contains(RegExp("[ 'Ñ]"))) {
        // video_player can't open asset names with spaces; use a temp copy.
        final name = path.split('/').last.replaceAll(RegExp(r"[ ']"), '_');
        final file = File('${Directory.systemTemp.path}/fsl_$name');
        if (!await file.exists()) {
          final data = await rootBundle.load(path);
          await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
        }
        c = VideoPlayerController.file(file);
      } else {
        c = VideoPlayerController.asset(path);
      }
      await c.initialize();
      await c.setVolume(0);
      await c.setLooping(true);
      if (!mounted) {
        c.dispose();
        return;
      }
      setState(() => _c = c);
      c.play();
    } catch (_) {}
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Dialog(
      backgroundColor: const Color(0xFF0F172A),
      insetPadding: const EdgeInsets.all(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.display,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.6,
              ),
              child: c == null
                  ? const SizedBox(
                      height: 200,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : AspectRatio(
                      aspectRatio: c.value.aspectRatio,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: VideoPlayer(c),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
