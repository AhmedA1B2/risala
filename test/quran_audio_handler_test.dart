import 'package:flutter_test/flutter_test.dart';
import 'package:risala/audio/quran_audio_handler.dart';

void main() {
  group('Quran media metadata', () {
    test('surah metadata keeps the surah and narration', () {
      final item = QuranAudioHandler.createQuranMediaItem(
        surahNumber: 18,
        riwoya: 'hafs',
        kind: 'surah',
        title: 'سورة الكهف',
        album: 'القرآن',
        artist: 'القارئ',
      );

      expect(item.extras?['surahNumber'], 18);
      expect(item.extras?['riwoya'], 'hafs');
      expect(item.extras?['kind'], 'surah');
      expect(item.title, 'سورة الكهف');
    });

    test('ayah metadata keeps the exact verse number', () {
      final item = QuranAudioHandler.createQuranMediaItem(
        surahNumber: 2,
        riwoya: 'qaloun',
        kind: 'ayah',
        title: 'الآية 255 · سورة البقرة',
        album: 'القرآن',
        artist: 'القارئ',
        verseNumber: 255,
      );

      expect(item.extras?['surahNumber'], 2);
      expect(item.extras?['riwoya'], 'qaloun');
      expect(item.extras?['kind'], 'ayah');
      expect(item.extras?['verseNumber'], 255);
      expect(item.extras?.containsKey('wordNumber'), isFalse);
    });

    test('word metadata keeps both verse and word numbers', () {
      final item = QuranAudioHandler.createQuranMediaItem(
        surahNumber: 1,
        riwoya: 'hafs',
        kind: 'word',
        title: 'الكلمة · الآية 1 · سورة الفاتحة',
        album: 'القرآن',
        artist: 'القارئ',
        verseNumber: 1,
        wordNumber: 3,
      );

      expect(item.extras?['kind'], 'word');
      expect(item.extras?['verseNumber'], 1);
      expect(item.extras?['wordNumber'], 3);
    });
  });
}
