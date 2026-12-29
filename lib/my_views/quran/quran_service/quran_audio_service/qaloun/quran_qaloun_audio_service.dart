import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';

import 'package:risala/models/reciters/qaloun/ayah_timing.dart';
import 'package:risala/my_views/quran/quran_service/quran_audio_file_store.dart';

class QuranQalounAudioService {
  QuranQalounAudioService({required this.player});

  /// Shared app-scoped player also used by the Hafs narration.
  final AudioPlayer player;
  bool get isPlaying => player.playing;

  /////////////////////////////////////////////////////////
Future<bool> checkInternet() async {
  try {
    final result = await InternetAddress.lookup(
      'google.com',
    ).timeout(
      const Duration(seconds: 4),
    );

    return result.isNotEmpty &&
        result.first.rawAddress.isNotEmpty;
  } on SocketException {
    return false;
  } on TimeoutException {
    return false;
  } catch (_) {
    return false;
  }
}

  /////////////////////////////////////////////////////////
  Future<void> playSurah(
    String urlReciter,
    int surah,
  ) async {
    final url = "$urlReciter${surah.toString().padLeft(3, '0')}.mp3";

    try {
      await player.stop();

      await player.setUrl(url);

      await player.play();
    } catch (e) {
      debugPrint("Play Surah Error: $e");

      try {
        await player.stop();
      } catch (_) {}

      rethrow;
    }
  }

  /////////////////////////////////////////////////////////
  Future<List<AyahTiming>> fetchAyahTimings(
    int surah,
  ) async {
    final url =
        "https://www.mp3quran.net/api/v3/ayat_timing?surah=$surah&read=75";

    try {
      final response = await http.get(
        Uri.parse(url),
      );

      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);

        return data
            .map(
              (item) => AyahTiming.fromJson(item),
            )
            .toList();
      }
    } catch (e) {
      debugPrint("Error fetching timings: $e");
    }

    return [];
  }

  /////////////////////////////////////////////////////////
  Future<void> playAyah(
    int surah,
    AyahTiming timing,
  ) async {
    final url =
        "https://server9.mp3quran.net/huthifi_qalon/${surah.toString().padLeft(3, '0')}.mp3";

    await player.stop();

    final audioSource = ClippingAudioSource(
      child: AudioSource.uri(
        Uri.parse(url),
      ),
      start: Duration(
        milliseconds: timing.startTime,
      ),
      end: Duration(
        milliseconds: timing.endTime,
      ),
    );

    await player.setAudioSource(audioSource);
    await player.seek(Duration.zero);
    await player.play();
  }

  /////////////////////////////////////////////////////////
  Future<String?> downloadSurah(
    String urlReciter,
    int surah,
    String surahName,
    String reciterid,
    Function(double progress)? onProgress,
  ) async {
    try {
      final existingPath = await findDownloadedSurahPath(
        surah,
        reciterid,
        surahName,
      );
      if (existingPath != null) return existingPath;

      final url = "$urlReciter${surah.toString().padLeft(3, '0')}.mp3";
      final file = await QuranAudioFileStore.fileForDownload(
        riwoya: 'qaloun',
        reciterId: reciterid,
        surah: surah,
      );
      await file.parent.create(recursive: true);

      await Dio().download(
        url,
        file.path,
        deleteOnError: true,
        onReceiveProgress: (received, total) {
          if (total > 0 && onProgress != null) {
            onProgress(received / total);
          }
        },
      );

      return file.path;
    } catch (e) {
      debugPrint("خطأ أثناء تنزيل السورة: $e");
      return null;
    }
  }

  Future<String?> findDownloadedSurahPath(
    int surah,
    String reciterid,
    String surahName,
  ) {
    return QuranAudioFileStore.findExistingSurah(
      riwoya: 'qaloun',
      reciterId: reciterid,
      surah: surah,
      surahName: surahName,
    );
  }

  Future<bool> isSurahDownloaded(
    int surah,
    String reciterid,
    String surahName,
  ) async {
    return await findDownloadedSurahPath(surah, reciterid, surahName) != null;
  }

  Future<void> stop() async {
    await player.stop();
  }

  // The shared player is owned by QuranAudioHandler.
}
