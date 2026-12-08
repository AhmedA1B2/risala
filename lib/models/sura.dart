import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:risala/translation/translation.dart';

class Surah {
  int number;
  String name;
  String englishName;
  String englishNameTranslation;
  int numberOfAyahs;
  String revelationType;

  Surah({
    required this.number,
    required this.name,
    required this.englishName,
    required this.englishNameTranslation,
    required this.numberOfAyahs,
    required this.revelationType,
  });

  factory Surah.fromMap(Map<String, dynamic> json) => Surah(
        number: json["number"] ?? 0,
        name: json["name"] ?? "",
        englishName: json["englishName"] ?? "",
        englishNameTranslation: json["englishNameTranslation"] ?? "",
        numberOfAyahs: json["numberOfAyahs"] ?? 0,
        revelationType: json["revelationType"] ?? "",
      );
}

/// All 114 surahs, read from disk once per app run.
Future<List<Surah>> loadSurahIndex() => _surahIndex ??= () async {
      try {
        final raw = await rootBundle.loadString('assets/json/surahs.json');
        return (json.decode(raw) as List<dynamic>)
            .map((e) => Surah.fromMap(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _surahIndex = null;
        rethrow;
      }
    }();
Future<List<Surah>>? _surahIndex;

/// The surah name in the interface language.
String surahDisplayName(Surah s) =>
    appLanguage == 'ar' ? s.name : s.englishName;
