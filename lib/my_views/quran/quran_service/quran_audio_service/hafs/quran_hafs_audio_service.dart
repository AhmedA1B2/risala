import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';

import 'package:risala/main.dart';
import 'package:risala/models/reciters/qaloun/ayah_timing.dart';
import 'package:risala/my_views/quran/quran_service/quran_audio_file_store.dart';

class QuranHafsAudioService {
  QuranHafsAudioService({required this.player});

  /// App-scoped player owned by QuranAudioHandler.
  final AudioPlayer player;
  bool get isPlaying => player.playing;

  ////////////////////////////////////////////////////////////
  // Dio
  ////////////////////////////////////////////////////////////

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(minutes: 5),
      sendTimeout: const Duration(seconds: 20),
      followRedirects: true,
      validateStatus: (status) {
        return status != null && status >= 200 && status < 300;
      },
    ),
  );

  ////////////////////////////////////////////////////////////
  // API
  ////////////////////////////////////////////////////////////

  final String clientId = "e3af92df-f3d7-4d3a-9ccc-152c532492ee";

  final String clientSecret = "1tfKz8HWd3w9iyGkBTkv_b~N8t";

  final String tokenEndpoint = "https://oauth2.quran.foundation/oauth2/token";

  String? _accessToken;

  ////////////////////////////////////////////////////////////
  // Cache
  ////////////////////////////////////////////////////////////

  final Map<String, List<AyahTiming>> _timingsCache = {};

  ////////////////////////////////////////////////////////////
  // Internet Check
  ////////////////////////////////////////////////////////////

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

  ////////////////////////////////////////////////////////////
  // Token
  ////////////////////////////////////////////////////////////

  Future<String?> fetchAccessToken() async {
    try {
      if (_accessToken != null) {
        return _accessToken;
      }

      final auth = 'Basic ${base64Encode(
        utf8.encode(
          '$clientId:$clientSecret',
        ),
      )}';

      final response = await http
          .post(
            Uri.parse(tokenEndpoint),
            headers: {
              'Content-Type': 'application/x-www-form-urlencoded',
              'Authorization': auth,
            },
            body: 'grant_type=client_credentials&scope=content',
          )
          .timeout(
            const Duration(seconds: 20),
          );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        _accessToken = data['access_token'];

        return _accessToken;
      }

      debugPrint(
        "Token Error: ${response.statusCode}",
      );
    } catch (e) {
      debugPrint(
        "Token Exception: $e",
      );
    }

    return null;
  }

  ////////////////////////////////////////////////////////////
  // Stop Current Audio Safely
  ////////////////////////////////////////////////////////////

  Future<void> _preparePlayer() async {
    try {
      await player.stop();

      await player.seek(
        Duration.zero,
      );
    } catch (_) {}
  }

  ////////////////////////////////////////////////////////////
  // Play Surah
  ////////////////////////////////////////////////////////////

  Future<void> playSurah(
    String urlReciter,
    int surah,
  ) async {
    await _preparePlayer();

    final url = "$urlReciter${surah.toString().padLeft(3, '0')}.mp3";

    try {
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
  ////////////////////////////////////////////////////////////
  // Fetch Ayah Timings
  ////////////////////////////////////////////////////////////

  Future<List<AyahTiming>> fetchAyahTimings(
    int surah,
    int reciter,
  ) async {
    try {
      //////////////////////////////////////////////////////
      // Default Reciter
      //////////////////////////////////////////////////////

      if (sharedPref.getInt("numOfReciter") == null ||
          sharedPref.getInt("numOfReciter")! > 18) {
        reciter = 4;
      }

      //////////////////////////////////////////////////////
      // Cache Key
      //////////////////////////////////////////////////////

      final cacheKey = "${surah}_$reciter";

      //////////////////////////////////////////////////////
      // Cache
      //////////////////////////////////////////////////////

      if (_timingsCache.containsKey(cacheKey)) {
        return _timingsCache[cacheKey]!;
      }

      //////////////////////////////////////////////////////
      // Request
      //////////////////////////////////////////////////////

      final url =
          "https://www.mp3quran.net/api/v3/ayat_timing?surah=$surah&read=$reciter";

      final response = await http
          .get(
            Uri.parse(url),
          )
          .timeout(
            const Duration(seconds: 20),
          );

      //////////////////////////////////////////////////////
      // Response
      //////////////////////////////////////////////////////

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

        final timings = data
            .map(
              (item) => AyahTiming.fromJson(item),
            )
            .toList();

        //////////////////////////////////////////////////////
        // Save Cache
        //////////////////////////////////////////////////////

        _timingsCache[cacheKey] = timings;

        return timings;
      }
    } catch (e) {
      debugPrint(
        "Timings Error: $e",
      );
    }

    return [];
  }
  ////////////////////////////////////////////////////////////
  // Play Ayah
  ////////////////////////////////////////////////////////////

  Future<bool> playAyah(
    String urlReciter,
    int surah,
    AyahTiming timing,
  ) async {
    try {
      //////////////////////////////////////////////////////
      // Default Reciter
      //////////////////////////////////////////////////////

      if (sharedPref.getInt(
                "numOfReciter",
              ) ==
              null ||
          sharedPref.getInt(
                "numOfReciter",
              )! >
              18) {
        urlReciter = "https://server11.mp3quran.net/shatri/";
      }

      //////////////////////////////////////////////////////
      // URL
      //////////////////////////////////////////////////////

      final url = "$urlReciter${surah.toString().padLeft(3, '0')}.mp3";

      //////////////////////////////////////////////////////
      // Validate Timing
      //////////////////////////////////////////////////////

      if (timing.endTime <= timing.startTime) {
        return false;
      }

      //////////////////////////////////////////////////////
      // Prepare Player
      //////////////////////////////////////////////////////

      await _preparePlayer();

      //////////////////////////////////////////////////////
      // Audio Source
      //////////////////////////////////////////////////////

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

      //////////////////////////////////////////////////////
      // Play
      //////////////////////////////////////////////////////

      await player.setAudioSource(
        audioSource,
      );

      await player.seek(Duration.zero);

      await player.play();

      return true;
    } catch (e) {
      debugPrint(
        "Play Ayah Error: $e",
      );

      return false;
    }
  }

  ////////////////////////////////////////////////////////////
  // Play Word
  ////////////////////////////////////////////////////////////

  Future<bool> playWord(
    int surah,
    int verse,
    int position,
  ) async {
    try {
      //////////////////////////////////////////////////////
      // Prepare
      //////////////////////////////////////////////////////

      await _preparePlayer();

      //////////////////////////////////////////////////////
      // Build URL
      //////////////////////////////////////////////////////

      final s = surah.toString().padLeft(
            3,
            '0',
          );

      final v = verse.toString().padLeft(
            3,
            '0',
          );

      final p = position.toString().padLeft(
            3,
            '0',
          );

      final audioUrl = "https://audio.qurancdn.com/wbw/${s}_${v}_$p.mp3";

      //////////////////////////////////////////////////////
      // Play
      //////////////////////////////////////////////////////

      await player.setUrl(
        audioUrl,
      );

      await player.play();

      return true;
    } catch (e) {
      debugPrint(
        "Play Word Error: $e",
      );

      return false;
    }
  }

  ////////////////////////////////////////////////////////////
  // Download Surah
  ////////////////////////////////////////////////////////////

  Future<String?> downloadSurah(
    String urlReciter,
    int surah,
    String surahName,
    String reciterNum,
    Function(double progress)? onProgress,
  ) async {
    try {
      final existingPath = await findDownloadedSurahPath(
        surah,
        int.tryParse(reciterNum) ?? 0,
        surahName,
      );
      if (existingPath != null) return existingPath;

      final url = "$urlReciter${surah.toString().padLeft(3, '0')}.mp3";
      final file = await QuranAudioFileStore.fileForDownload(
        riwoya: 'hafs',
        reciterId: reciterNum,
        surah: surah,
      );
      await file.parent.create(recursive: true);

      await _dio.download(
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
      debugPrint("Download Error: $e");
      return null;
    }
  }

  Future<String?> findDownloadedSurahPath(
    int surah,
    int reciterNum,
    String surahName,
  ) {
    return QuranAudioFileStore.findExistingSurah(
      riwoya: 'hafs',
      reciterId: reciterNum.toString(),
      surah: surah,
      surahName: surahName,
    );
  }

  Future<bool> isSurahDownloaded(
    int surah,
    int reciterNum,
    String surahName,
  ) async {
    return await findDownloadedSurahPath(surah, reciterNum, surahName) != null;
  }

  ////////////////////////////////////////////////////////////
  // Clear Cache
  ////////////////////////////////////////////////////////////

  void clearTimingsCache() {
    _timingsCache.clear();
  }

  /////////////////////////////////////////////////////////////
  Future<void> stop() async {
    await player.stop();
  }

  /////////////////////////////////////////////////////////

  // The app-scoped audio handler owns this player and keeps it alive when
  // the Quran reader route is removed.
}
