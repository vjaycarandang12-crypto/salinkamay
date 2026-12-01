import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Text-to-speech voice (male or female) for Camera Translator and Text-to-FSL.
class VoiceProvider with ChangeNotifier {
  bool _isMale;
  bool get isMale => _isMale;

  VoiceProvider({bool isMale = true}) : _isMale = isMale;

  Future<void> setMale(bool value) async {
    if (_isMale == value) return;
    _isMale = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ttsMale', value);
    notifyListeners();
  }
}

/// Picks a male or female voice for the current language (Filipino first, then
/// English). Returns true if a matching voice was set.
Future<bool> applyVoiceGender(FlutterTts tts, {required bool male, bool english = false}) async {
  // Google TTS voice names don't say "male"/"female", so also match known voice IDs.
  const knownMale = ['fil-ph-x-fid', 'en-us-x-iom', 'en-us-x-iol', 'en-us-x-tpd'];
  const knownFemale = ['fil-ph-x-fie', 'fil-ph-x-cfc', 'fil-ph-x-fic', 'en-us-x-sfg', 'en-us-x-tpf'];
  final known = male ? knownMale : knownFemale;
  final want = male ? 'male' : 'female';
  Map? best;
  try {
    final voices = (await tts.getVoices as List?) ?? [];
    int bestRank = 999;
    for (final v in voices) {
      if (v is! Map) continue;
      final name = '${v['name']}'.toLowerCase();
      final locale = '${v['locale']}'.toLowerCase();
      if (english && !locale.startsWith('en')) continue;
      int rank = known.indexWhere((id) => name.startsWith(id));
      if (rank == -1) {
        final gender = '${v['gender']}'.toLowerCase();
        final tagged = male
            ? (name.contains('male') && !name.contains('female')) || gender == want
            : name.contains('female') || gender == want;
        if (!tagged) continue;
        rank = (locale.startsWith('fil') || locale.startsWith('tl')) ? 20 : 50;
      }
      // Prefer offline voices so it works without internet.
      if (name.contains('network')) rank += 10;
      if (rank < bestRank) {
        bestRank = rank;
        best = v;
      }
    }
    if (best != null) {
      await tts.setVoice({'name': '${best['name']}', 'locale': '${best['locale']}'});
    }
  } catch (_) {}
  return best != null;
}
