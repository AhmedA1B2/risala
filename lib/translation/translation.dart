import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:risala/main.dart';
import 'package:risala/models/translation.dart';

/// The translation asset is immutable during an app session, so read and
/// decode it only once instead of doing disk/asset work on every lookup.
Future<Map<String, dynamic>>? _translationDataFuture;
final Map<String, Translation> _translationCache = {};

Future<Map<String, dynamic>> _loadTranslationData() {
  return _translationDataFuture ??= _readTranslationData();
}

Future<Map<String, dynamic>> _readTranslationData() async {
  try {
    final source =
        await rootBundle.loadString('assets/language/the_translation.json');
    final decoded = jsonDecode(source);

    // The current asset format is a one-element list containing the locale
    // map. Accept a direct map as well to keep the loader resilient.
    final dynamic value =
        decoded is List && decoded.isNotEmpty ? decoded.first : decoded;

    if (value is! Map) {
      throw const FormatException(
        'Translation asset must contain a map of locale codes.',
      );
    }

    return Map<String, dynamic>.from(value);
  } catch (_) {
    // Do not retain a failed future: a later call must be able to retry.
    _translationDataFuture = null;
    rethrow;
  }
}

String _resolveLanguage(String? language, Map<String, dynamic> data) {
  final requested = (language ??
          sharedPref.getString('selectedValue') ??
          'ar')
      .trim()
      .toLowerCase();

  if (data.containsKey(requested)) return requested;

  final baseLanguage = requested.split(RegExp(r'[-_]')).first;
  if (data.containsKey(baseLanguage)) return baseLanguage;

  return data.containsKey('ar') ? 'ar' : data.keys.first.toString();
}

Map<String, dynamic> _localeMap(
  Map<String, dynamic> root,
  String language,
) {
  final dynamic localeData = root[language];
  final dynamic value = localeData is List && localeData.isNotEmpty
      ? localeData.first
      : localeData;

  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }

  return <String, dynamic>{};
}

/// Loads the selected locale and preserves the existing public API.
Future<List<Translation>> loadTranslation(String? lang) async {
  final root = await _loadTranslationData();
  final language = _resolveLanguage(lang, root);
  final cached = _translationCache[language];

  if (cached != null) return <Translation>[cached];

  final translation = Translation.fromMap(root, language);
  _translationCache[language] = translation;
  return <Translation>[translation];
}

/// Looks up a translated value without rebuilding every Translation object.
Future<String> translate(String key) async {
  final root = await _loadTranslationData();
  final language = _resolveLanguage(
    sharedPref.getString('selectedValue') ?? 'ar',
    root,
  );

  var value = _localeMap(root, language)[key];

  // Arabic is the fallback for a missing or invalid localized value.
  if (value is! String || value.trim().isEmpty) {
    value = _localeMap(root, 'ar')[key];
  }

  return value is String && value.trim().isNotEmpty ? value : key;
}
