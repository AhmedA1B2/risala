import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Stores downloaded Quran recitations in the app's private support directory.
///
/// App-private storage works with Android scoped storage and does not require
/// broad storage permissions. The legacy public Music paths are checked as a
/// read-only fallback so older downloads can still be used when accessible.
class QuranAudioFileStore {
  QuranAudioFileStore._();

  static Future<File> fileForDownload({
    required String riwoya,
    required String reciterId,
    required int surah,
  }) async {
    final root = await getApplicationSupportDirectory();
    final safeRiwoya = riwoya == 'qaloun' ? 'qaloun' : 'hafs';
    final safeReciterId =
        reciterId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
    final paddedSurah = surah.toString().padLeft(3, '0');

    return File(
      '${root.path}/quran_audio/$safeRiwoya/reciter_$safeReciterId/'
      '$paddedSurah.mp3',
    );
  }

  /// Returns the current app-private file or an accessible file from an
  /// older release. A null result means that no complete local file exists.
  static Future<String?> findExistingSurah({
    required String riwoya,
    required String reciterId,
    required int surah,
    required String surahName,
  }) async {
    try {
      final current = await fileForDownload(
        riwoya: riwoya,
        reciterId: reciterId,
        surah: surah,
      );
      if (await current.exists() && await current.length() > 0) {
        return current.path;
      }

      final paddedSurah = surah.toString().padLeft(3, '0');
      final legacyPaths = riwoya == 'qaloun'
          ? [
              '/storage/emulated/0/Music/Risala Quran/Qaloun$reciterId/'
                  '$paddedSurah - $surahName.mp3',
            ]
          : [
              // Path written by the previous Hafs download service.
              '/storage/emulated/0/Music/Risala Quran/Hafs$reciterId/'
                  '$paddedSurah - $surahName.mp3',
              // Path expected by an older version of the Quran reader.
              '/storage/emulated/0/Music/Risala Quran/$reciterId/'
                  '$paddedSurah - $surahName--$reciterId.mp3',
            ];

      for (final path in legacyPaths) {
        final legacyFile = File(path);
        if (await legacyFile.exists() && await legacyFile.length() > 0) {
          return legacyFile.path;
        }
      }

      // Also search by the numeric surah prefix. Older releases used the
      // current interface language in the filename, so a language change
      // must not make an existing download disappear.
      final legacyDirectories = riwoya == 'qaloun'
          ? [
              '/storage/emulated/0/Music/Risala Quran/Qaloun$reciterId',
            ]
          : [
              '/storage/emulated/0/Music/Risala Quran/Hafs$reciterId',
              '/storage/emulated/0/Music/Risala Quran/$reciterId',
            ];

      for (final directoryPath in legacyDirectories) {
        final directory = Directory(directoryPath);
        if (!await directory.exists()) continue;

        await for (final entity in directory.list(followLinks: false)) {
          if (entity is! File) continue;
          final name = entity.uri.pathSegments.isEmpty
              ? ''
              : entity.uri.pathSegments.last;
          if (!name.startsWith('$paddedSurah - ') &&
              !name.startsWith('$paddedSurah-')) {
            continue;
          }
          if (name.toLowerCase().endsWith('.mp3') &&
              await entity.length() > 0) {
            return entity.path;
          }
        }
      }
    } catch (_) {
      // A legacy public folder may be inaccessible under scoped storage.
    }

    return null;
  }
}
