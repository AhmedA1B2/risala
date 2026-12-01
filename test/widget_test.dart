import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risala/translation/translation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('translation asset contains all supported locales and matching keys',
      () async {
    final source =
        await rootBundle.loadString('assets/language/the_translation.json');
    final decoded = jsonDecode(source) as List<dynamic>;
    final locales = Map<String, dynamic>.from(decoded.first as Map);
    final arabic = _localeMap(locales['ar']);

    expect(locales.keys, containsAll(<String>[
      'ar', 'en', 'sp', 'it', 'in', 'cn', 'bn', 'ru', 'jp',
    ]));
    expect(arabic, isNotEmpty);

    for (final entry in locales.entries) {
      final translated = _localeMap(entry.value);
      expect(
        translated.keys,
        containsAll(arabic.keys),
        reason: 'Locale ${entry.key} is missing translation keys.',
      );
      for (final key in arabic.keys) {
        expect(
          translated[key],
          isA<String>(),
          reason: 'Locale ${entry.key} has a non-string value for $key.',
        );
        expect(
          (translated[key] as String).trim(),
          isNotEmpty,
          reason: 'Locale ${entry.key} has an empty value for $key.',
        );
      }
    }
  });

  test('loadTranslation creates a translation for each supported locale',
      () async {
    for (final locale in <String>[
      'ar', 'en', 'sp', 'it', 'in', 'cn', 'bn', 'ru', 'jp',
    ]) {
      final translations = await loadTranslation(locale);
      expect(translations, hasLength(1), reason: 'Locale: $locale');
      expect(translations.single.theQuran, isNotEmpty,
          reason: 'Locale: $locale');
    }
  });

  test('unknown locale falls back to Arabic', () async {
    final translations = await loadTranslation('unknown-locale');
    final arabic = await loadTranslation('ar');

    expect(translations.single.theQuran, arabic.single.theQuran);
  });
}

Map<String, dynamic> _localeMap(dynamic value) {
  final dynamic locale = value is List && value.isNotEmpty
      ? value.first
      : value;
  return Map<String, dynamic>.from(locale as Map);
}
