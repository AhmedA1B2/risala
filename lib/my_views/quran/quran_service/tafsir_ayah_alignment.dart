import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Maps each Qalun verse number to the Hafs verse number(s) containing the
/// same Quran text. Tafsir files stay untouched and keep their Hafs numbering.
class TafsirAyahAlignment {
  TafsirAyahAlignment._();

  static final Map<int, Future<Map<int, List<int>>>> _cache = {};

  static Future<List<int>> hafsAyahsForQalounAyah(
    int surahNumber,
    int qalounAyahNumber,
  ) async {
    try {
      final mapping = await _cache.putIfAbsent(
        surahNumber,
        () => _loadSurahMapping(surahNumber),
      );
      return mapping[qalounAyahNumber] ?? const <int>[];
    } catch (_) {
      _cache.remove(surahNumber);
      rethrow;
    }
  }

  static Future<Map<int, List<int>>> _loadSurahMapping(
    int surahNumber,
  ) async {
    final hafsJson = await rootBundle.loadString(
      'assets/json/quran/hafs/surahs/$surahNumber.json',
    );
    final qalounJson = await rootBundle.loadString(
      'assets/json/quran/qaloun/surahs/$surahNumber.json',
    );

    final hafs = jsonDecode(hafsJson) as List<dynamic>;
    final qaloun = jsonDecode(qalounJson) as List<dynamic>;

    return compute(
      _buildAlignmentInBackground,
      <String, dynamic>{
        'hafs': hafs,
        'qaloun': qaloun,
      },
    );
  }
}

/// Pure function kept public so the alignment can be tested with small
/// Quran-text fixtures without loading assets.
Map<int, List<int>> buildQalounToHafsAyahMap({
  required List<Map<String, dynamic>> hafsVerses,
  required List<Map<String, dynamic>> qalounVerses,
}) {
  final hafsWords = <String>[];
  final hafsWordAyahs = <int>[];

  for (final verse in hafsVerses) {
    final ayahNumber = _readAyahNumber(verse['verse_number']);
    final content = verse['content']?.toString() ?? '';
    for (final word in _normalizedWords(content)) {
      hafsWords.add(word);
      hafsWordAyahs.add(ayahNumber);
    }
  }

  final qalounGroups = <({int ayah, List<String> words})>[];
  final qalounWords = <String>[];

  for (final verse in qalounVerses) {
    final ayahNumber = _readAyahNumber(verse['verse_number']);
    final words = _normalizedWords(verse['content']?.toString() ?? '');
    qalounGroups.add((ayah: ayahNumber, words: words));
    qalounWords.addAll(words);
  }

  final result = <int, List<int>>{};
  var hafsCursor = 0;
  var qalounCursor = 0;

  for (final group in qalounGroups) {
    final matchedHafsAyahs = <int>[];
    var matchedWords = 0;

    for (var wordIndex = 0; wordIndex < group.words.length; wordIndex++) {
      final found = _findNextMatchingWord(
        qalounWords: qalounWords,
        qalounIndex: qalounCursor,
        hafsWords: hafsWords,
        hafsStart: hafsCursor,
      );

      qalounCursor++;

      if (found < 0) continue;

      matchedWords++;
      hafsCursor = found + 1;

      final hafsAyah = hafsWordAyahs[found];
      if (matchedHafsAyahs.isEmpty ||
          matchedHafsAyahs.last != hafsAyah) {
        if (!matchedHafsAyahs.contains(hafsAyah)) {
          matchedHafsAyahs.add(hafsAyah);
        }
      }
    }

    // A low-confidence match is deliberately omitted. Returning no tafsir is
    // safer than presenting an explanation belonging to a neighbouring ayah.
    final coverage =
        group.words.isEmpty ? 0.0 : matchedWords / group.words.length;
    if (coverage >= 0.5 && matchedHafsAyahs.isNotEmpty) {
      result[group.ayah] = matchedHafsAyahs;
    }
  }

  return result;
}

int _findNextMatchingWord({
  required List<String> qalounWords,
  required int qalounIndex,
  required List<String> hafsWords,
  required int hafsStart,
}) {
  if (qalounIndex >= qalounWords.length ||
      hafsStart >= hafsWords.length) {
    return -1;
  }

  const lookAheadLimit = 16;
  const contextWords = 3;
  final target = qalounWords[qalounIndex];
  final end = (hafsStart + lookAheadLimit + 1).clamp(0, hafsWords.length);

  var bestIndex = -1;
  var bestContextScore = -1;

  for (var candidate = hafsStart; candidate < end; candidate++) {
    if (hafsWords[candidate] != target) continue;

    var contextScore = 0;
    for (var offset = 1; offset <= contextWords; offset++) {
      final qIndex = qalounIndex + offset;
      final hIndex = candidate + offset;
      if (qIndex >= qalounWords.length || hIndex >= hafsWords.length) {
        break;
      }
      if (qalounWords[qIndex] != hafsWords[hIndex]) break;
      contextScore++;
    }

    if (contextScore > bestContextScore) {
      bestIndex = candidate;
      bestContextScore = contextScore;
      if (contextScore == contextWords) break;
    }
  }

  return bestIndex;
}

int _readAyahNumber(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

List<String> _normalizedWords(String text) {
  return text
      .split(RegExp(r'\\s+'))
      .map(_normalizeArabicWord)
      .where((word) => word.isNotEmpty)
      .toList(growable: false);
}

String _normalizeArabicWord(String word) {
  var value = word;

  // Remove tashkeel, Quranic annotation marks and tatweel. These differ
  // considerably between the Hafs and Qalun text assets.
  value = value.replaceAll(
    RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]'),
    '',
  );
  value = value.replaceAll('ـ', '');

  // Normalize common orthographic forms while keeping genuinely different
  // letters/words distinct (for example, زكريا and زكرياء).
  value = value
      .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ے', 'ي')
      .replaceAll('ی', 'ي')
      .replaceAll('ک', 'ك');

  // Ignore punctuation and non-letter Quranic signs attached to words.
  value = value.replaceAll(
    RegExp(r'[^\u0621-\u064A\u066E-\u06D3\u06FA-\u06FC]'),
    '',
  );
  return value;
}

Map<int, List<int>> _buildAlignmentInBackground(
  Map<String, dynamic> params,
) {
  final hafsRaw = params['hafs'] as List<dynamic>;
  final qalounRaw = params['qaloun'] as List<dynamic>;

  final hafsVerses = hafsRaw
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
  final qalounVerses = qalounRaw
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);

  return buildQalounToHafsAyahMap(
    hafsVerses: hafsVerses,
    qalounVerses: qalounVerses,
  );
}
