import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// UI language (English or Tagalog). Sign labels and predictions are not translated.
class LanguageProvider with ChangeNotifier {
  bool _isTagalog;
  bool get isTagalog => _isTagalog;

  LanguageProvider({bool isTagalog = false}) : _isTagalog = isTagalog;

  Future<void> setTagalog(bool value) async {
    if (_isTagalog == value) return;
    _isTagalog = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isTagalog', value);
    notifyListeners();
  }
}

extension TrContext on BuildContext {
  /// Returns [en] or [tl] for the chosen UI language. Call only inside build().
  String tr(String en, String tl) =>
      Provider.of<LanguageProvider>(this).isTagalog ? tl : en;
}
