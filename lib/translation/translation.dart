import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:risala/main.dart';
import 'package:risala/models/translation.dart';

// The translation file is decoded once and each language is built once.
List<dynamic>? _decoded;
final Map<String, List<Translation>> _byLanguage = {};
Translation? _current;

/// Languages the app ships, in display order.
const List<({String code, String name})> appLanguages = [
  (code: 'ar', name: 'العربية'),
  (code: 'en', name: 'English'),
  (code: 'sp', name: 'Español'),
  (code: 'in', name: 'Bahasa Indonesia'),
  (code: 'cn', name: '中文'),
  (code: 'bn', name: 'বাংলা'),
  (code: 'it', name: 'Italiano'),
  (code: 'ru', name: 'Русский'),
  (code: 'jp', name: '日本語'),
];

/// The saved interface language.
String get appLanguage => sharedPref.getString('selectedValue') ?? 'ar';

bool get appIsRtl => appLanguage == 'ar';

/// Rebuilds the app when the language, narration or text sizes change.
final ValueNotifier<int> appSettingsNotifier = ValueNotifier<int>(0);

/// The translation for the saved language. Loaded before `runApp`, so screens
/// can read it synchronously instead of each one waiting on its own future.
Translation get tr => _current!;

/// Loads (or reloads) [tr] for the saved language.
Future<void> ensureTranslation() async {
  final list = await loadTranslation(appLanguage);
  if (list.isNotEmpty) _current = list.first;
}

/// Reads the translations for [lang] from the bundled JSON file.
Future<List<Translation>> loadTranslation(String? lang) async {
  lang ??= appLanguage;

  final cached = _byLanguage[lang];
  if (cached != null) return cached;

  _decoded ??= json.decode(
    await rootBundle.loadString('assets/language/the_translation.json'),
  ) as List<dynamic>;

  final list =
      _decoded!.map((item) => Translation.fromMap(item, lang!)).toList();
  _byLanguage[lang] = list;
  return list;
}

/// Translates a single key.
Future<String> translate(String key) async {
  final translations = await loadTranslation(appLanguage);
  try {
    final item = translations.firstWhere((t) => t.key == key);
    return item.text;
  } catch (e) {
    return key;
  }
}
