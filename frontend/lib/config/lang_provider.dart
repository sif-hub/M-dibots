import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'translations.dart';

class LangProvider extends ChangeNotifier {
  String _lang = 'fr';

  String get lang => _lang;

  /// Traduit une clé (cherche dans translations + extras)
  String t(String key) =>
      kTranslations[_lang]?[key] ??
      kExtraTranslations[_lang]?[key] ??
      kTranslations['fr']?[key] ??
      kExtraTranslations['fr']?[key] ??
      key;

  /// Charge la langue depuis SharedPreferences
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('lang') ?? 'fr';
    _lang = kTranslations.containsKey(saved) ? saved : 'fr';
    notifyListeners();
  }

  /// Change la langue et la persiste
  Future<void> setLang(String code) async {
    if (!kTranslations.containsKey(code)) return;
    _lang = code;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang', code);
    notifyListeners();
  }
}
